import Foundation

/// Reading the phone's storage.
extension ADB {
    /// What a folder of the phone holds, hidden files left out, in no particular order.
    func items(in folder: String, on serial: String) async throws -> [PhoneItem] {
        // One line per entry: type/size/date/./name. A name can never contain the separator.
        let output = try await run(["shell", """
            cd \(Self.quote(folder + "/")) && find . -maxdepth 1 -mindepth 1 ! -name '.*' -exec stat -c '%F/%s/%Y/%n' {} +
            """], on: serial)
        return Self.parseItems(output, in: folder)
    }

    static func parseItems(_ output: String, in folder: String) -> [PhoneItem] {
        return output.split(whereSeparator: \.isNewline).compactMap { line in
            let parts = line.split(separator: "/", maxSplits: 4).map(String.init)
            guard parts.count == 5, let size = Int64(parts[1]), let seconds = TimeInterval(parts[2]) else { return nil }
            return PhoneItem(name: parts[4], path: folder + "/" + parts[4], isFolder: parts[0] == "directory",
                             size: size, date: Date(timeIntervalSince1970: seconds))
        }
    }

    /// The photos and videos of a folder that Android's media database knows,
    /// as the address of each one by its path.
    func media(in folder: String, on serial: String) async throws -> [String: String] {
        // The database uses the real location of /sdcard, and doubles quotes like any SQL.
        let real = folder.replacingOccurrences(of: PhoneFolder.root, with: Self.storage, options: .anchored)
        let like = real.replacingOccurrences(of: "'", with: "''") + "/%"
        let filter = "_data LIKE '\(like)' AND _data NOT LIKE '\(like)/%' AND media_type IN (1,3)"
        return Self.addresses(of: try await mediaEntries(where: filter, on: serial))
    }

    /// Every video of the internal storage, whatever its folder.
    func videos(on serial: String) async throws -> (items: [PhoneItem], media: [String: String]) {
        let filter = "_data LIKE '\(Self.storage)/%' AND media_type = 3"
        let found = try await mediaEntries(where: filter, on: serial)
        return (found.map(\.item), Self.addresses(of: found))
    }

    private static let storage = "/storage/emulated/0"

    private typealias MediaEntry = (item: PhoneItem, address: String)

    private static func addresses(of entries: [MediaEntry]) -> [String: String] {
        Dictionary(entries.map { ($0.item.path, $0.address) }) { first, _ in first }
    }

    private func mediaEntries(where filter: String, on serial: String) async throws -> [MediaEntry] {
        let output = try await run(["shell", """
            content query --uri content://media/external/file \
            --projection _id:media_type:_size:date_modified:_data --where \(Self.quote(filter))
            """], on: serial)
        let pattern = #/_id=(\d+), media_type=(\d), _size=(\w+), date_modified=(\w+), _data=(.+)$/#
        return output.split(whereSeparator: \.isNewline).compactMap { line in
            guard let match = String(line).firstMatch(of: pattern) else { return nil }
            let path = PhoneFolder.root + String(match.5).dropFirst(Self.storage.count)
            // The size or date may be missing, written as NULL.
            let item = PhoneItem(name: (path as NSString).lastPathComponent, path: path, isFolder: false,
                                 size: Int64(match.3) ?? 0,
                                 date: Date(timeIntervalSince1970: TimeInterval(match.4) ?? 0))
            let kind = match.2 == "1" ? "images" : "video"
            return (item, "content://media/external/\(kind)/media/\(match.1)")
        }
    }

    /// The small picture Android keeps of a photo or video.
    func thumbnail(of media: String, on serial: String) async throws -> Data {
        // Reading Android's own file takes a tenth of a second, against seconds to ask for it
        // through `content`, which is left for the files that have none yet.
        let id = media.split(separator: "/").last ?? ""
        let folder = media.contains("/video/") ? "Movies" : "Pictures"
        let command = "cat /sdcard/\(folder)/.thumbnails/\(id).jpg 2>/dev/null || content read --uri \(media)/thumbnail"
        return try await Shell.run(path, ["-s", serial, "exec-out", command])
    }

    /// Bytes taken by a file or by everything inside a folder.
    func size(of item: PhoneItem, on serial: String) async throws -> Int64 {
        guard item.isFolder else { return item.size }
        let output = try await run(["shell", "du -sk \(Self.quote(item.path))"], on: serial)
        return (output.split(whereSeparator: \.isWhitespace).first.flatMap { Int64($0) } ?? 0) * 1024
    }

    /// Copies a file or folder of the phone into a folder of the Mac, keeping its date.
    func pull(_ path: String, into folder: URL, from serial: String,
              progress: @escaping @Sendable (Double) -> Void) async throws {
        try await Shell.runInTerminal(self.path, ["-s", serial, "pull", "-a", path, folder.path]) { output in
            if let percent = Self.parsePercent(output) { progress(Double(percent) / 100) }
        }
    }
}
