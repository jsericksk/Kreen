import Foundation

/// One screen recording. Uses scrcpy when installed (with audio, no time limit),
/// otherwise Android's own `screenrecord` (no audio, 3 minutes at most).
final class Recording {
    let serial: String
    let destination: URL
    let usesScrcpy: Bool

    private let adb: ADB
    private var process = Process()
    private let log = FileManager.default.temporaryDirectory
        .appendingPathComponent("kreen-\(UUID().uuidString).log")
    private var remotePath = ""
    private var remotePID = ""

    var isRunning: Bool { process.isRunning }

    init(adb: ADB, serial: String, destination: URL, scrcpy: String?) throws {
        self.adb = adb
        self.serial = serial
        self.destination = destination
        usesScrcpy = scrcpy != nil

        FileManager.default.createFile(atPath: log.path, contents: nil)
        let logHandle = try FileHandle(forWritingTo: log)

        if let scrcpy {
            process = Scrcpy.process(scrcpy, adb: adb.path, arguments: [
                "--serial", serial, "--no-playback", "--no-window", "--audio-codec=aac", "--record", destination.path,
            ])
            process.standardOutput = logHandle
            process.standardError = logHandle
            try process.run()
        } else {
            remotePath = "/sdcard/kreen-\(Int(Date().timeIntervalSince1970)).mp4"
            let out = Pipe()
            process.executableURL = URL(fileURLWithPath: adb.path)
            // The shell prints its PID and then becomes screenrecord, so we can stop exactly this one.
            process.arguments = ["-s", serial, "shell", "echo $$; exec screenrecord \(remotePath)"]
            process.standardOutput = out
            process.standardError = logHandle
            try process.run()
            remotePID = String(decoding: out.fileHandleForReading.availableData, as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    /// Stops the recording and leaves the video at `destination`.
    func stop() async throws {
        defer { try? FileManager.default.removeItem(at: log) }

        if process.isRunning {
            if usesScrcpy {
                process.interrupt()
            } else {
                try await adb.run(["shell", "kill", "-INT", remotePID], on: serial)
            }
            await waitForExit()
        }

        if !usesScrcpy {
            try await adb.run(["pull", remotePath, destination.path], on: serial)
            try await adb.run(["shell", "rm", remotePath], on: serial)
        }

        let size = (try? destination.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard size > 0 else {
            try? FileManager.default.removeItem(at: destination)
            let text = (try? String(contentsOf: log, encoding: .utf8)) ?? ""
            let reason = tr("The recording is empty. Check that the phone screen is on.",
                            "A gravação ficou vazia. Verifique se a tela do celular está ligada.",
                            "La grabación quedó vacía. Comprueba que la pantalla del teléfono esté encendida.")
            throw KreenError(message: "\(reason)\n\(text.suffix(400))")
        }
    }

    private func waitForExit() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            DispatchQueue.global().async { [process] in
                process.waitUntilExit()
                continuation.resume()
            }
        }
    }
}
