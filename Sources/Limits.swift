import Foundation

struct Window: Decodable {
    let usedPercent: Double
    let windowDurationMins: Int?
    let resetsAt: Double?
    var remaining: Int { Int(max(0, min(100, 100 - usedPercent)).rounded()) }
    var isLow: Bool { remaining <= 15 }
    var name: String {
        guard let m = windowDurationMins, m > 0 else { return Language.text("window") }
        if m == 10080 { return Language.text("weekly") }
        if m % 1440 == 0 { return Language.text("days", m / 1440) }
        if m % 60 == 0 { return Language.text("hours", m / 60) }
        return Language.text("minutes", m)
    }
}

struct Limits: Decodable {
    struct Credits: Decodable {
        let balance: String?
        let unlimited: Bool?
        let hasCredits: Bool?
    }
    let primary, secondary: Window?
    let planType: String?
    let credits: Credits?
    var windows: [Window] { [primary,secondary].compactMap { $0 }.sorted { ($0.windowDurationMins ?? Int.max) < ($1.windowDurationMins ?? Int.max) } }
    var plan: String {
        switch planType {
        case "prolite": return "Pro Lite"
        case "proplus": return "Pro Plus"
        case nil: return "Codex"
        default: return planType?.capitalized ?? "Codex"
        }
    }
    var creditText: String? {
        guard let c = credits else { return nil }
        if c.unlimited == true { return Language.text("unlimited") }
        guard let balance = c.balance, c.hasCredits == true || windows.isEmpty else { return nil }
        return balance + " cr"
    }
    var isDisplayLow: Bool { windows.first?.isLow == true }
    var display: String {
        if let w = windows.first { return "\(w.remaining)%" }
        return credits?.unlimited == true ? "∞" : creditText ?? "—"
    }
}

enum Reader {
    static let paths = ["/opt/homebrew/bin/codex","/usr/local/bin/codex",
        "/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex",
        "/Applications/Codex.app/Contents/Resources/codex"]
    static var home: URL {
        if let path = ProcessInfo.processInfo.environment["CODEX_HOME"] { return URL(fileURLWithPath:path) }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")
    }
    static func fast() -> Bool {
        guard let text = try? String(contentsOf:home.appendingPathComponent("config.toml"),encoding:.utf8) else { return false }
        var fast = false
        text.enumerateLines { line, stop in
            let s = line.trimmingCharacters(in: .whitespaces)
            if s.hasPrefix("[") { stop = true }
            if s.hasPrefix("service_tier") {
                fast = s.range(of: #"^service_tier\s*=\s*["'](fast|priority)["']"#, options: .regularExpression) != nil
                stop = true
            }
        }
        return fast
    }

    private struct Response: Decodable {
        struct Payload: Decodable { let rateLimits: Limits? }
        let id: Int
        let result: Payload?
    }

    enum Failure: Error { case missing, unavailable }
    static func fetch() throws -> Limits {
        guard let path = paths.first(where:FileManager.default.isExecutableFile) else { throw Failure.missing }
        let task = Process(), input = Pipe(), output = Pipe()
        task.executableURL = URL(fileURLWithPath:path)
        task.arguments = ["app-server"]
        task.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        task.environment = env
        task.standardInput = input
        task.standardOutput = output
        task.standardError = FileHandle.nullDevice
        try task.run()
        let timeout = DispatchWorkItem { if task.isRunning { task.terminate() } }
        DispatchQueue.global().asyncAfter(deadline:.now()+18, execute:timeout)
        defer {
            try? input.fileHandleForWriting.close()
            for _ in 0..<20 where task.isRunning { Thread.sleep(forTimeInterval:0.025) }
            if task.isRunning { task.terminate() }
            timeout.cancel()
        }
        func send(_ text: String) throws {
            try input.fileHandleForWriting.write(contentsOf:Data((text+"\n").utf8))
        }
        try send(#"{"id":1,"method":"initialize","params":{"clientInfo":{"name":"codex_cloud","version":"0.1.0"}}}"#)
        let decoder = JSONDecoder()
        var buffer = Data()
        while buffer.count < 8_000_000 {
            let data = output.fileHandleForReading.availableData
            if data.isEmpty { break }
            buffer.append(data)
            while let end = buffer.firstIndex(of:10) {
                let response = try? decoder.decode(Response.self, from: buffer[..<end])
                buffer.removeSubrange(...end)
                guard let response else { continue }
                guard let result = response.result else { throw Failure.unavailable }
                if response.id == 1 {
                    try send(#"{"method":"initialized","params":{}}"#)
                    try send(#"{"id":2,"method":"account/rateLimits/read","params":{}}"#)
                } else if response.id == 2 {
                    guard let quota = result.rateLimits else { throw Failure.unavailable }
                    return quota
                }
            }
        }
        throw Failure.unavailable
    }
}
