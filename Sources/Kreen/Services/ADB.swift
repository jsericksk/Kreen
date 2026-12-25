import Foundation

/// Every conversation with the phone goes through adb.
struct ADB {
    let path: String

    @discardableResult
    func run(_ arguments: [String], on serial: String? = nil) async throws -> String {
        let prefix = serial.map { ["-s", $0] } ?? []
        let data = try await Shell.run(path, prefix + arguments)
        return String(decoding: data, as: UTF8.self)
    }

    func devices() async throws -> [Device] {
        Self.parseDevices(try await run(["devices", "-l"]))
    }

    static func parseDevices(_ output: String) -> [Device] {
        // Wireless serials may contain spaces, so split at the state, not at the first space.
        let pattern = #/^(.+?)\s+(device|unauthorized|offline)\b(.*)$/#
        return output.split(whereSeparator: \.isNewline).compactMap { line in
            guard let match = String(line).firstMatch(of: pattern) else { return nil }
            let serial = String(match.1)
            let model = String(match.3)
                .split(separator: " ")
                .first { $0.hasPrefix("model:") }
                .map { $0.dropFirst("model:".count).replacingOccurrences(of: "_", with: " ") }
            return Device(serial: serial, state: String(match.2), model: model ?? serial)
        }
    }

    func screenshot(on serial: String, to destination: URL) async throws {
        let data = try await Shell.run(path, ["-s", serial, "exec-out", "screencap", "-p"])
        guard data.starts(with: [0x89, 0x50, 0x4E, 0x47]) else {
            throw KreenError(message: tr("The phone did not return a valid image.", "O celular não devolveu uma imagem válida.", "El teléfono no devolvió una imagen válida."))
        }
        try data.write(to: destination)
    }

    /// Copies a file to the phone's Download folder, or installs it if it is an APK.
    func send(_ file: URL, to serial: String) async throws {
        if file.pathExtension.lowercased() == "apk" {
            try await run(["install", "-r", file.path], on: serial)
        } else {
            try await run(["push", file.path, "/sdcard/Download/"], on: serial)
            for path in Self.remotePaths(of: file, in: "/storage/emulated/0/Download") {
                try await publish(path, on: serial)
            }
        }
    }

    /// A pushed file stays "pending" in Android's media database, and galleries hide it,
    /// until it is scanned. `touch` also dates it now, so it shows up among the newest.
    private func publish(_ path: String, on serial: String) async throws {
        let quoted = Self.quote(path)
        let uri = Self.quote("file://" + (path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path))
        // The broadcast is for Android 10 and older, which has no `scan_file`.
        try await run(["shell", """
            touch \(quoted); content call --uri content://media --method scan_file --arg \(quoted); \
            am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d \(uri)
            """], on: serial)
    }

    /// Where `adb push` puts a file, or every file inside a folder.
    static func remotePaths(of local: URL, in remoteFolder: String) -> [String] {
        let target = remoteFolder + "/" + local.lastPathComponent
        var isFolder: ObjCBool = false
        FileManager.default.fileExists(atPath: local.path, isDirectory: &isFolder)
        guard isFolder.boolValue else { return [target] }
        let inside = FileManager.default.enumerator(atPath: local.path)?.compactMap { $0 as? String } ?? []
        return inside.compactMap { name in
            var isSubfolder: ObjCBool = false
            FileManager.default.fileExists(atPath: local.path + "/" + name, isDirectory: &isSubfolder)
            return isSubfolder.boolValue ? nil : target + "/" + name
        }
    }

    /// Quotes a text for the phone's shell.
    static func quote(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// Android answers `connect` and `pair` with exit code 0 even when they fail.
    func connect(_ address: String) async throws {
        let output = try await run(["connect", address])
        guard output.contains("connected to") else { throw KreenError(message: output) }
    }

    func pair(_ address: String, code: String) async throws {
        let output = try await run(["pair", address, code])
        guard output.contains("Successfully paired") else { throw KreenError(message: output) }
    }
}
