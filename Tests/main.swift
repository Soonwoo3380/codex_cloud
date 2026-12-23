import Foundation

func parse(_ json: String) throws -> Limits {
    try JSONDecoder().decode(Limits.self, from:Data(json.utf8))
}
let weekly = try parse(#"{"primary":{"windowDurationMins":10080,"usedPercent":25},"secondary":null}"#)
precondition(weekly.display == "75%" && weekly.windows.first?.name == (Language.code == "ko" ? "주간" : "Weekly"))
let both = try parse(#"{"primary":{"windowDurationMins":10080,"usedPercent":25},"secondary":{"windowDurationMins":300,"usedPercent":26}}"#)
precondition(both.display == "74%" && both.windows.first?.name == (Language.code == "ko" ? "5시간" : "5-hour limit"))
let credits = try parse(#"{"credits":{"balance":"123","unlimited":false}}"#)
precondition(credits.display == "123 cr")
let uncapped = try parse(#"{"credits":{"unlimited":true}}"#)
precondition(uncapped.display == "∞")
let empty = try parse("{}")
precondition(empty.display == "—")
let exhausted = try parse(#"{"primary":{"usedPercent":101}}"#)
precondition(exhausted.display == "0%")
let atThreshold = try parse(#"{"primary":{"windowDurationMins":10080,"usedPercent":85}}"#)
let aboveThreshold = try parse(#"{"primary":{"windowDurationMins":300,"usedPercent":84},"secondary":{"windowDurationMins":10080,"usedPercent":99}}"#)
precondition(atThreshold.isDisplayLow && exhausted.isDisplayLow)
precondition(!aboveThreshold.isDisplayLow && aboveThreshold.windows.last?.isLow == true)
precondition(!credits.isDisplayLow && !uncapped.isDisplayLow && !empty.isDisplayLow)
print("8 quota tests passed")

let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
defer { try? FileManager.default.removeItem(at:dir) }
let detector = Activity(root:dir)
func record(_ name: String,_ events: [String]) throws {
    let lines = events.map { "{\"type\":\"event_msg\",\"payload\":{\"type\":\"\($0)\"}}\n" }.joined()
    try Data(lines.utf8).write(to:dir.appendingPathComponent("rollout-\(name).jsonl"))
}
precondition(!detector.running())
try record("a",["task_started",String(repeating:"x",count:80000)])
precondition(detector.running())
try record("b",["task_started"])
try record("a",["task_started","task_complete"])
precondition(detector.running())
try record("b",["task_started","turn_aborted"])
precondition(!detector.running())
try record("a",["task_started"])
precondition(detector.running())
precondition(!detector.running(now:Date().addingTimeInterval(901)))
print("6 activity tests passed")

if let i = CommandLine.arguments.firstIndex(of:"--expect") {
    precondition(Language.code == CommandLine.arguments[i+1])
    precondition(Language.text("remaining", 74) == (Language.code == "ko" ? "74% 남음" : "74% left"))
    print("Localization passed:", Language.code)
}

let chats = dir.appendingPathComponent("chats")
try FileManager.default.createDirectory(at: chats, withIntermediateDirectories: true)
let tracker = Activity(root: chats)
func chat(_ id: String, _ minute: Int, _ model: String, _ effort: String?, ended: Bool = false, sub: Bool = false) throws {
    let source = sub ? #"{"subagent":"review"}"# : #""vscode""#
    let level = String(decoding: try JSONEncoder().encode(effort), as: UTF8.self)
    var lines = [
        #"{"type":"session_meta","payload":{"source":\#(source)}}"#,
        #"{"type":"event_msg","payload":{"type":"task_started"}}"#,
        #"{"timestamp":"2026-01-01T00:\#(minute):00.000Z","type":"turn_context","payload":{"model":"\#(model)","effort":\#(level)}}"#
    ]
    if ended { lines.append(#"{"type":"event_msg","payload":{"type":"task_complete"}}"#) }
    try lines.joined(separator: "\n").write(to: chats.appendingPathComponent("rollout-\(id).jsonl"), atomically: true, encoding: .utf8)
}
try chat("user", 10, "gpt-6.3-astra", "medium")
try chat("review", 40, "codex-auto-review", "low")
try chat("sub", 50, "gpt-6.3-astra", "high", sub:true)
precondition(tracker.current().title == "GPT-6.3 Astra" && tracker.current().reasoning == "Medium")
try chat("other", 20, "gpt-6.2-sol", "xhigh")
precondition(tracker.current().title == "GPT-6.2 Sol" && tracker.current().reasoning == "XHigh")
try chat("other", 20, "gpt-6.2-sol", "xhigh", ended:true)
precondition(tracker.current().working && tracker.current().reasoning == "Medium")
try chat("user", 10, "gpt-6.3-astra", "medium", ended:true)
precondition(!tracker.current().working && tracker.current().reasoning == "XHigh")
precondition(Activity(root:chats).current(now:Date().addingTimeInterval(901)).title == "GPT-6.2 Sol")
try chat("missing", 30, "gpt-6.2-sol", nil)
precondition(tracker.current().reasoning == "—")
print("6 conversation tests passed")

let full = try parse(#"{"primary":{"windowDurationMins":10080,"usedPercent":0}}"#)
let otherPlan = try parse(#"{"planType":"plus","primary":{"windowDurationMins":10080,"usedPercent":0}}"#)
for source in [nil, full, both, otherPlan, credits] {
    precondition(Refill(from: source, to: full) == nil)
}
precondition(Refill(from: weekly, to: atThreshold) == nil)
for remaining in [0, 5, 12, 99] {
    let source = try parse("{\"primary\":{\"windowDurationMins\":10080,\"usedPercent\":\(100 - remaining)}}")
    let spin = Refill(from: source, to: full)!
    precondition(spin.stops.sorted() == [1.74, 2.16, 2.60])
    precondition(spin.visibility(at: 0) == 1 && spin.visibility(at: 2.60) == 0)
    precondition(spin.visibility(at: Refill.duration) > 0.999)
    precondition((0...2).map { spin.reel($0, at: 0).digit }.joined() == String(remaining))
    for i in 0...2 {
        let final = spin.reel(i, at: spin.stops[i])
        precondition(final.offset == 0 && final.digit == (i == 0 ? "1" : "0"))
        precondition(spin.reel(i, at: spin.stops[i] - 0.05).offset > 0)
    }
}
print("Refill transitions passed")

// Exercise backward reads across a block boundary, including an incomplete record
// that is finished by a later append.
let large = dir.appendingPathComponent("large")
try FileManager.default.createDirectory(at: large, withIntermediateDirectories: true)
let log = large.appendingPathComponent("rollout-large.jsonl")
let scanner = Activity(root: large)
let startEvent = #"{"type":"event_msg","payload":{"type":"task_started"}}"#
let context = #"{"type":"turn_context","payload":{"model":"demo","effort":"high"}}"#
let endEvent = #"{"type":"event_msg","payload":{"type":"task_complete"}}"#
let padding = String(repeating: "x", count: 65536 - context.utf8.count + 6)
let lines = [startEvent, context, padding]
try Data(lines.joined(separator: "\n").utf8).write(to: log)
precondition(scanner.current() == Conversation(working: true, model: "demo", effort: "high"))
let writer = try FileHandle(forWritingTo: log)
try writer.seekToEnd()
try writer.write(contentsOf: Data(("\n" + endEvent.dropLast()).utf8))
precondition(scanner.current().working)
try writer.write(contentsOf: Data("}\n".utf8))
precondition(scanner.current() == Conversation(working: false, model: "demo", effort: "high"))
try writer.write(contentsOf: Data((startEvent + "\n").utf8))
precondition(scanner.current() == Conversation(working: true))
try writer.write(contentsOf: Data((context + "\n").utf8))
precondition(scanner.current() == Conversation(working: true, model: "demo", effort: "high"))
try writer.close()
print("Chunked and incremental activity reads passed")
