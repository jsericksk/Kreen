import Foundation

/// How far along the files being sent to the phone, or downloaded from it, are.
struct Transfer {
    var fileName = ""
    var index = 0
    let count: Int
    let totalBytes: Int64
    var sentBytes: Int64 = 0
    var isDownload = false
    /// APKs are installed by adb, which reports no progress for them.
    var isInstalling = false
    let start = Date.now

    var fraction: Double {
        totalBytes > 0 ? min(Double(sentBytes) / Double(totalBytes), 1) : 0
    }

    /// Estimated from the average speed so far; nil while it is too early to tell.
    var secondsLeft: Int? {
        let elapsed = Date.now.timeIntervalSince(start)
        guard elapsed > 1, fraction > 0.02, fraction < 1 else { return nil }
        return Int((elapsed * (1 - fraction) / fraction).rounded(.up))
    }

    /// Size of a file, or of everything inside a folder.
    static func size(of url: URL) -> Int64 {
        let manager = FileManager.default
        var isFolder: ObjCBool = false
        guard manager.fileExists(atPath: url.path, isDirectory: &isFolder) else { return 0 }
        let paths = isFolder.boolValue
            ? (manager.enumerator(atPath: url.path)?.compactMap { $0 as? String } ?? []).map { url.path + "/" + $0 }
            : [url.path]
        return paths.reduce(0) { total, path in
            let attributes = try? manager.attributesOfItem(atPath: path)
            guard attributes?[.type] as? FileAttributeType != .typeDirectory else { return total }
            return total + ((attributes?[.size] as? Int64) ?? 0)
        }
    }
}
