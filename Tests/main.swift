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
print("6 quota tests passed")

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
