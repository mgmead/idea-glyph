import Foundation
import CoreServices

public final class FileWatcher {
    public enum Event {
        case file(path: String, contentsSample: String?)
    }

    private let folderURL: URL
    private var streamRef: FSEventStreamRef?
    private let onEvent: (Event) -> Void

    public init(path: URL, onEvent: @escaping (Event) -> Void) {
        self.folderURL = path
        self.onEvent = onEvent
    }

    public static func defaultWatchFolder() -> URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let url = home.appendingPathComponent("IGWatch", isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    public func start() {
        let callback: FSEventStreamCallback = { (streamRef, clientCallBackInfo, numEvents, eventPaths, eventFlags, eventIds) in
            let fileWatcher = Unmanaged<FileWatcher>.fromOpaque(clientCallBackInfo!).takeUnretainedValue()
            guard let paths = unsafeBitCast(eventPaths, to: NSArray.self) as? [String] else { return }
            for path in paths {
                fileWatcher.process(path: path)
            }
        }

        var context = FSEventStreamContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        streamRef = FSEventStreamCreate(nil,
                                        callback,
                                        &context,
                                        [folderURL.path] as CFArray,
                                        FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
                                        1.0,
                                        FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagNoDefer))
        if let s = streamRef {
            FSEventStreamScheduleWithRunLoop(s, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            FSEventStreamStart(s)
        }
    }

    public func stop() {
        if let s = streamRef {
            FSEventStreamStop(s)
            FSEventStreamInvalidate(s)
            FSEventStreamRelease(s)
        }
        streamRef = nil
    }

    private func process(path: String) {
        var isDir: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: path, isDirectory: &isDir)
        guard exists, !isDir.boolValue else { return }
        // Sample small files and names
        let filename = (path as NSString).lastPathComponent
        var sample: String? = nil
        if let attrs = try? FileManager.default.attributesOfItem(atPath: path), let size = attrs[.size] as? NSNumber, size.intValue <= 262_144 {
            if let data = try? Data(contentsOf: URL(fileURLWithPath: path)) {
                sample = String(data: data.prefix(64 * 1024), encoding: .utf8)
            }
        }
        // Sidecar: if file is .ig.txt and small, treat its content as glyph
        if filename.lowercased().hasSuffix(".ig.txt") {
            if sample == nil, let data = try? Data(contentsOf: URL(fileURLWithPath: path)) {
                sample = String(data: data, encoding: .utf8)
            }
        }
        onEvent(.file(path: path, contentsSample: sample))
    }
}
