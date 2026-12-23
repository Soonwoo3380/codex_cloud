import Foundation

struct Conversation: Equatable {
    var working = false
    var model: String?
    var effort: String?

    var title: String {
        guard let model else { return "—" }
        return model.split(separator: "-").map {
            $0.lowercased() == "gpt" ? "GPT" : $0.capitalized
        }.joined(separator: " ").replacingOccurrences(of: "GPT ", with: "GPT-")
    }
    var reasoning: String {
        guard let effort else { return "—" }
        return effort == "xhigh" ? "XHigh" : effort.capitalized
    }
}

/// Called on a serial queue. Cache only timestamps, status and display metadata.
final class Activity {
    private struct Entry {
        let modified: Date
        let bytes: Int
        let turn: Date
        let info: Conversation?
    }
    private var cache: [URL: Entry] = [:]
    private let root: URL
    init(root: URL = Reader.home.appendingPathComponent("sessions")) { self.root = root }

    func running(now: Date = Date()) -> Bool { current(now: now).working }

    func current(now: Date = Date()) -> Conversation {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey]
        guard let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: Array(keys),
                                                         options: [.skipsHiddenFiles]) else { return Conversation() }
        var candidates: [(URL, Date, Int)] = []
        for case let url as URL in files where url.pathExtension == "jsonl" && url.lastPathComponent.hasPrefix("rollout-") {
            guard let a = try? url.resourceValues(forKeys: keys), a.isSymbolicLink == false,
                  a.isRegularFile == true, let modified = a.contentModificationDate, let size = a.fileSize else { continue }
            candidates.append((url, modified, size))
        }
        var recent: [URL: Entry] = [:]
        var best: (Conversation, Date)?
        for (url, modified, bytes) in candidates.sorted(by: { $0.1 > $1.1 }) {
            let fresh = now.timeIntervalSince(modified) < 900
            if !fresh, let best, best.0.working || best.1 >= modified { break }
            let entry: Entry
            if let old = cache[url], old.modified == modified, old.bytes == bytes {
                entry = old
            } else {
                entry = Self.read(url, modified, bytes, prior: cache[url])
            }
            recent[url] = entry
            guard var info = entry.info else { continue }
            info.working = info.working && fresh
            if !info.working && info.model == nil { continue }
            if let best {
                if best.0.working && !info.working { continue }
                if best.0.working == info.working && best.1 >= entry.turn { continue }
            }
            best = (info, entry.turn)
        }
        cache = recent
        return best?.0 ?? Conversation()
    }

    private static func read(_ url: URL, _ modified: Date, _ size: Int, prior: Entry?) -> Entry {
        let skipped = Entry(modified: modified, bytes: size, turn: modified, info: nil)
        guard let file = try? FileHandle(forReadingFrom: url) else { return skipped }
        defer { try? file.close() }
        guard let first = try? file.read(upToCount: 262144)?.split(separator: 10, maxSplits: 1).first else { return skipped }
        if let meta = try? JSONSerialization.jsonObject(with: Data(first)) as? [String: Any],
           meta["type"] as? String == "session_meta", let fields = meta["payload"] as? [String: Any] {
            if let source = fields["source"] as? [String: Any], source["subagent"] != nil { return skipped }
            if let source = fields["source"] as? String, ["subagent","review"].contains(source) { return skipped }
        }
        let offset = max(0, size - 4 * 1024 * 1024)
        do { try file.seek(toOffset: UInt64(offset)) } catch { return skipped }
        guard let data = try? file.read(upToCount: size - offset) else { return skipped }
        let appended = (prior?.bytes ?? Int.max) < size
        var info = appended ? prior?.info ?? Conversation() : Conversation()
        var turn = appended ? prior?.turn ?? modified : modified
        var statusFound = false, contextFound = false
        var end = data.endIndex
        // Walk backwards so even large tool output lines are skipped without decoding them.
        while end > 0 {
            let start = data[..<end].lastIndex(of: 10).map { $0 + 1 } ?? 0
            if start == 0 && offset > 0 { break }
            let line = data[start..<end]
            end = max(0, start - 1)
            let head = String(decoding: line.prefix(150), as: UTF8.self)
            guard head.contains("\"turn_context\"") || head.contains("\"event_msg\"") else { continue }
            if head.contains("\"event_msg\"") && !["task_started","task_complete","turn_aborted"].contains(where: head.contains) { continue }
            guard let record = try? JSONSerialization.jsonObject(with: Data(line)) as? [String: Any],
                  let payload = record["payload"] as? [String: Any] else { continue }
            if record["type"] as? String == "turn_context" && !contextFound {
                let model = payload["model"] as? String
                if model?.lowercased().hasPrefix("codex-auto-review") == true { return skipped }
                info.model = model
                info.effort = payload["effort"] as? String
                if let stamp = record["timestamp"] as? String {
                    turn = (try? Date(stamp, strategy: .iso8601.time(includingFractionalSeconds: true)))
                        ?? (try? Date(stamp, strategy: .iso8601)) ?? modified
                }
                contextFound = true
            } else if record["type"] as? String == "event_msg", let kind = payload["type"] as? String {
                if !statusFound && ["task_started","task_complete","turn_aborted"].contains(kind) {
                    info.working = kind == "task_started"
                    statusFound = true
                }
                if kind == "task_started" && !contextFound {
                    info.model = nil
                    info.effort = nil
                    turn = modified
                    break
                }
            }
            if statusFound && contextFound { break }
        }
        return Entry(modified: modified, bytes: size, turn: turn, info: info)
    }
}
