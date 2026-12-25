import Foundation

/// A screenshot or video found in the save folder.
struct SavedFile: Identifiable, Equatable {
    let url: URL
    let date: Date
    let size: Int

    var id: URL { url }

    static func list(in folder: URL) -> [SavedFile] {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey]
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles)) ?? []
        return urls.compactMap { url in
            guard ["png", "mp4"].contains(url.pathExtension.lowercased()),
                  let values = try? url.resourceValues(forKeys: keys) else { return nil }
            return SavedFile(url: url, date: values.contentModificationDate ?? .distantPast, size: values.fileSize ?? 0)
        }
    }
}
