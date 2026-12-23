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
    private var cache: [String: Entry] = [:]
    private let root: URL
    init(root: URL = Reader.home.appendingPathComponent("sessions")) { self.root = root }

    func running(now: Date = Date()) -> Bool { current(now: now).working }

    func current(now: Date = Date()) -> Conversation {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey]
        guard let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: Array(keys),
                                                         options: [.skipsHiddenFiles]) else { return Conversation() }
        // A prefetched URL retains its resource dictionary. Keep only the path and stat values.
        var candidates: [(String, Date, Int)] = []
        while autoreleasepool(invoking: {
            guard let url = files.nextObject() as? URL else { return false }
            if url.pathExtension == "jsonl", url.lastPathComponent.hasPrefix("rollout-"),
               let a = try? url.resourceValues(forKeys: keys), a.isSymbolicLink == false,
               a.isRegularFile == true, let modified = a.contentModificationDate, let size = a.fileSize {
                candidates.append((url.path, modified, size))
            }
            return true
        }) {}
        candidates.sort { $0.1 > $1.1 }
        var recent: [String: Entry] = [:]
        var best: (Conversation, Date)?
        for (path, modified, bytes) in candidates {
            let fresh = now.timeIntervalSince(modified) < 900
            if !fresh, let best, best.0.working || best.1 >= modified { break }
            let entry: Entry
            if let old = cache[path], old.modified == modified, old.bytes == bytes {
                entry = old
            } else {
                entry = autoreleasepool {
                    Self.read(URL(fileURLWithPath: path), modified, bytes, prior: cache[path])
                }
            }
            recent[path] = entry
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
        guard !isExcluded(file) else { return skipped }
        // Resume only at a complete record boundary. Revisit an unterminated last line.
        var offset = max(0, size - 4 * 1024 * 1024)
        var partialStart = offset > 0
        let appended = (prior?.bytes ?? Int.max) < size
        if let prior, appended, prior.info != nil, prior.bytes > offset,
           (try? file.seek(toOffset: UInt64(prior.bytes - 1))) != nil,
           (try? file.read(upToCount: 1))?.first == 10 {
            offset = prior.bytes
            partialStart = false
        }
        var info = appended ? prior?.info ?? Conversation() : Conversation()
        var turn = appended ? prior?.turn ?? modified : modified
        var statusFound = false, contextFound = false
        var cursor = size
        var lineEnd = size
        // Track absolute line boundaries instead of accumulating large tool output.
        scan: while cursor > offset {
            let count = min(64 * 1024, cursor - offset)
            cursor -= count
            guard let block = readBytes(file, at: cursor, count: count) else { return skipped }
            var end = count
            while end > 0 {
                let newline = block[..<end].lastIndex(of: 10)
                if newline == nil && (cursor > offset || partialStart) { break }
                let start = (newline ?? -1) + 1
                end = newline ?? 0
                let length = lineEnd - (cursor + start)
                lineEnd = cursor + start - 1
                guard length > 0 else { continue }
                let available = min(length, count - start)
                let line = block[start..<(start + available)]
                let head: String
                if available < min(length, 150) {
                    guard let prefix = readBytes(file, at: cursor + start, count: min(length, 150)) else { continue }
                    head = String(decoding: prefix, as: UTF8.self)
                } else {
                    head = String(decoding: line.prefix(150), as: UTF8.self)
                }
                guard head.contains("\"turn_context\"") || head.contains("\"event_msg\"") else { continue }
                if head.contains("\"event_msg\"") && !["task_started","task_complete","turn_aborted"].contains(where: head.contains) { continue }
                let bytes = available == length ? line : readBytes(file, at: cursor + start, count: length)
                guard let bytes, let record = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any],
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
                        break scan
                    }
                }
                if statusFound && contextFound { break scan }
            }
        }
        return Entry(modified: modified, bytes: size, turn: turn, info: info)
    }

    private static func readBytes(_ file: FileHandle, at offset: Int, count: Int) -> Data? {
        do {
            try file.seek(toOffset: UInt64(offset))
            guard let data = try file.read(upToCount: count), data.count == count else { return nil }
            return data
        } catch { return nil }
    }

    private static func isExcluded(_ file: FileHandle) -> Bool {
        var header = Data()
        while header.count < 262144, let block = try? file.read(upToCount: 16384) {
            let end = block.firstIndex(of: 10) ?? block.endIndex
            header.append(block[..<end])
            if end < block.endIndex { break }
        }
        guard let meta = try? JSONSerialization.jsonObject(with: header) as? [String: Any],
              meta["type"] as? String == "session_meta",
              let fields = meta["payload"] as? [String: Any] else { return false }
        if let source = fields["source"] as? [String: Any] { return source["subagent"] != nil }
        return ["subagent", "review"].contains(fields["source"] as? String ?? "")
    }
}
