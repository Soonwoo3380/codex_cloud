import Foundation

/// Access only local session files. Never persist lines or return message contents.
final class Activity {
    private struct Entry {
        let modified: Date
        let bytes: Int
        let active: Bool
    }
    private var cache: [URL: Entry] = [:]
    private let root: URL
    init(root: URL = Reader.home.appendingPathComponent("sessions")) { self.root = root }

    func running(now: Date = Date()) -> Bool {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey]
        guard let files = FileManager.default.enumerator(at:root,includingPropertiesForKeys:Array(keys),options:[.skipsHiddenFiles]) else { return false }
        var recent: [URL: Entry] = [:]
        for case let url as URL in files where url.pathExtension == "jsonl" && url.lastPathComponent.hasPrefix("rollout-") {
            guard let attrs = try? url.resourceValues(forKeys:keys), attrs.isSymbolicLink == false,
                  attrs.isRegularFile == true, let modified = attrs.contentModificationDate,
                  now.timeIntervalSince(modified) < 900, let bytes = attrs.fileSize else { continue }
            if let old = cache[url], old.modified == modified, old.bytes == bytes {
                recent[url] = old
            } else {
                let prior = cache[url]
                let fallback = (prior?.bytes ?? Int.max) < bytes && prior?.active == true
                recent[url] = Entry(modified:modified,bytes:bytes,active: Self.latest(url,bytes) ?? fallback)
            }
        }
        cache = recent
        return recent.values.contains { $0.active }
    }

    // Check the event header only. A task name quoted in chat text isn't an event.
    private static func latest(_ url: URL, _ size: Int) -> Bool? {
        guard let handle = try? FileHandle(forReadingFrom:url) else { return nil }
        defer { try? handle.close() }
        var end = size
        let floor = max(0,size-4*1024*1024)
        var prefix = Data()
        while end > floor {
            let offset = max(floor,end-65536)
            do {
                try handle.seek(toOffset:UInt64(offset))
                guard var block = try handle.read(upToCount:end-offset) else { break }
                block.append(prefix)
                let lines = block.split(separator:10,omittingEmptySubsequences:false)
                for line in lines.dropFirst(offset == 0 ? 0 : 1).reversed() {
                    let head = String(decoding:line.prefix(180),as:UTF8.self)
                    guard let range = head.range(of:#""type":"event_msg","payload":{"type":""#) else { continue }
                    let event = head[range.upperBound...]
                    if event.hasPrefix("task_started\"") { return true }
                    if event.hasPrefix("task_complete\"") || event.hasPrefix("turn_aborted\"") { return false }
                }
                prefix = Data(lines.first?.prefix(180) ?? Data())
                end = offset
            } catch { return nil }
        }
        return nil
    }
}
