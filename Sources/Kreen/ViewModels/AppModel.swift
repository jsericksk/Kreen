import AppKit
import Observation

/// State and actions of the app. Views read it and call it; it talks to the services.
@MainActor
@Observable
final class AppModel {
    var devices: [Device] = []
    var selectedSerial: String?
    var status = ""
    var errorMessage: String?
    var lastFile: URL?
    /// File shown in the Quick Look panel.
    var preview: URL?
    var recordingStart: Date?
    var isBusy = false
    var savedFiles: [SavedFile] = []

    var language = Language.current {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Language.key)
            // Also switches the system menus, the next time the app opens.
            UserDefaults.standard.set([language.rawValue], forKey: "AppleLanguages")
            status = ""
        }
    }

    /// Where both screenshots and videos are saved.
    var folder = AppModel.savedFolder() {
        didSet { UserDefaults.standard.set(folder.path, forKey: "folder") }
    }

    /// Whether a screenshot or video opens in a preview once it is saved.
    var showPreview = UserDefaults.standard.object(forKey: "showPreview") as? Bool ?? true {
        didSet { UserDefaults.standard.set(showPreview, forKey: "showPreview") }
    }

    static let defaultFolder = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Kreen", isDirectory: true)

    private static func savedFolder() -> URL {
        UserDefaults.standard.string(forKey: "folder").map { URL(fileURLWithPath: $0, isDirectory: true) }
            ?? defaultFolder
    }

    /// Screenshots and videos found in the folder, newest first.
    func reloadFiles() {
        let found = SavedFile.list(in: folder)
            .filter { $0.url.lastPathComponent != recording?.destination.lastPathComponent }
            .sorted { $0.date > $1.date }
        if found != savedFiles { savedFiles = found }
    }

    let adb = Tools.adb.map { ADB(path: $0) }
    private(set) var scrcpy = Tools.scrcpy
    private var recording: Recording?
    private var mirror: Process?

    var selected: Device? { devices.first { $0.serial == selectedSerial } }
    var isRecording: Bool { recording != nil }
    var canAct: Bool { selected?.isReady == true && !isBusy }

    func watchDevices() async {
        guard let adb else { return }
        while !Task.isCancelled {
            if let found = try? await adb.devices() {
                if found != devices { devices = found }
                if selected == nil { selectedSerial = found.first(where: \.isReady)?.serial ?? found.first?.serial }
            }
            scrcpy = Tools.scrcpy
            // A recording can end on its own (3 minute limit, cable unplugged).
            if let recording, !recording.isRunning, !isBusy { await stopRecording() }
            try? await Task.sleep(for: .seconds(2))
        }
    }

    /// Moves files to the Trash, from where they can still be recovered.
    func moveToTrash(_ files: [URL]) {
        do {
            for file in files {
                try FileManager.default.trashItem(at: file, resultingItemURL: nil)
                if file.lastPathComponent == lastFile?.lastPathComponent {
                    lastFile = nil
                    status = ""
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        reloadFiles()
    }

    func takeScreenshot() async {
        guard let adb, let serial = selectedSerial else { return }
        await perform(tr("Capturing screen…", "Capturando tela…", "Capturando pantalla…")) {
            let file = try self.newFile(prefix: "Screenshot", ext: "png")
            try await adb.screenshot(on: serial, to: file)
            self.finish(file, tr("Screenshot saved", "Screenshot salvo", "Captura guardada"))
        }
    }

    func startRecording() {
        guard let adb, let serial = selectedSerial, recording == nil else { return }
        do {
            let file = try newFile(prefix: tr("Recording", "Gravação", "Grabación"), ext: "mp4")
            recording = try Recording(adb: adb, serial: serial, destination: file, scrcpy: scrcpy)
            recordingStart = .now
            status = scrcpy == nil
                ? tr("Recording (no audio, up to 3 min)…", "Gravando (sem áudio, até 3 min)…", "Grabando (sin audio, hasta 3 min)…")
                : tr("Recording…", "Gravando…", "Grabando…")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func stopRecording() async {
        guard let current = recording, !isBusy else { return }
        await perform(tr("Saving video…", "Salvando vídeo…", "Guardando video…")) {
            defer {
                self.recording = nil
                self.recordingStart = nil
            }
            try await current.stop()
            self.finish(current.destination, tr("Video saved", "Vídeo salvo", "Video guardado"))
        }
    }

    func send(_ files: [URL]) async {
        guard let adb, let serial = selectedSerial, canAct else { return }
        await perform(tr("Sending…", "Enviando…", "Enviando…")) {
            for (index, file) in files.enumerated() {
                let progress = "\(file.lastPathComponent) (\(index + 1)/\(files.count))…"
                self.status = tr("Sending \(progress)", "Enviando \(progress)", "Enviando \(progress)")
                try await adb.send(file, to: serial)
            }
            let name = files[0].lastPathComponent, count = files.count
            self.status = count == 1
                ? tr("\(name) sent", "\(name) enviado", "\(name) enviado")
                : tr("\(count) files sent", "\(count) arquivos enviados", "\(count) archivos enviados")
        }
    }

    func openMirror() {
        guard let adb, let scrcpy, let serial = selectedSerial, mirror?.isRunning != true else { return }
        let process = Scrcpy.process(scrcpy, adb: adb.path,
                                     arguments: ["--serial", serial, "--window-title", "Kreen"])
        do {
            try process.run()
            mirror = process
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func connect(address: String, pairingAddress: String, code: String) async -> Bool {
        guard let adb else { return false }
        var ok = false
        await perform(tr("Connecting…", "Conectando…", "Conectando…")) {
            if !pairingAddress.isEmpty { try await adb.pair(pairingAddress, code: code) }
            if !address.isEmpty { try await adb.connect(address) }
            self.status = tr("Ready", "Pronto", "Listo")
            ok = true
        }
        return ok
    }

    func shutdown() async {
        await stopRecording()
        mirror?.terminate()
    }

    func perform(_ message: String, _ work: () async throws -> Void) async {
        isBusy = true
        status = message
        defer { isBusy = false }
        do {
            try await work()
        } catch {
            status = ""
            errorMessage = error.localizedDescription
        }
    }

    private func finish(_ file: URL, _ message: String) {
        lastFile = file
        if showPreview { preview = file }
        status = "\(message): \(file.lastPathComponent)"
        reloadFiles()
    }

    private func newFile(prefix: String, ext: String) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH.mm.ss.SSS"
        return folder.appendingPathComponent("\(prefix) \(formatter.string(from: .now)).\(ext)")
    }
}
