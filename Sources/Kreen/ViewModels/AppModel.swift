import AppKit
import Observation

/// State and actions of the app. Views read it and call it; it talks to the services.
@MainActor
@Observable
final class AppModel {
    var devices: [Device] = []
    var selectedSerial: String?
    var status = ""
    /// File name inside `status` that the footer highlights.
    var statusFile: String?
    var errorMessage: String?
    /// Notice that disappears by itself, unlike `status`.
    var toast: String?
    var lastFile: URL?
    /// File shown in the Quick Look panel.
    var preview: URL?
    var recordingStart: Date?
    var isBusy = false
    /// Set while files are being sent.
    var transfer: Transfer?
    /// The running send or download, so that it can be cancelled.
    @ObservationIgnored var transferTask: Task<Void, Error>?
    var savedFiles: [SavedFile] = []
    @ObservationIgnored let thumbnails: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 1000
        return cache
    }()
    @ObservationIgnored var thumbnailLoads = 0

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

    /// Here, not in the view, because the ⌘, menu item opens the screen too.
    var showingSettings = false

    /// Whether an APK sent to the phone is installed, instead of only copied like any file.
    var installAPKs = UserDefaults.standard.bool(forKey: "installAPKs") {
        didSet { UserDefaults.standard.set(installAPKs, forKey: "installAPKs") }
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
    @ObservationIgnored private var hardwareIDs: [String: String] = [:]

    /// Paired phones announcing themselves on the network, for `reconnect`.
    @ObservationIgnored let connectFinder = ServiceFinder(type: "_adb-tls-connect._tcp.")
    @ObservationIgnored var phoneSeenSince: Date?
    @ObservationIgnored var lastReconnect = Date.distantPast
    @ObservationIgnored var lastRestart = Date.distantPast

    var selected: Device? { devices.first { $0.serial == selectedSerial } }
    var isRecording: Bool { recordingStart != nil }
    var canAct: Bool { selected?.isReady == true && !isBusy }

    func watchDevices() async {
        guard let adb else { return }
        while !Task.isCancelled {
            if let listed = try? await adb.devices() {
                let found = Device.onePerPhone(await identified(listed, using: adb), selected: selectedSerial)
                if found != devices { devices = found }
                // The selected connection may have been merged into another one of the same phone.
                if selected == nil { selectedSerial = found.first(where: \.isReady)?.serial ?? found.first?.serial }
                if found.contains(where: \.isReady) {
                    phoneSeenSince = nil
                } else {
                    await reconnect(using: adb)
                }
            }
            scrcpy = Tools.scrcpy
            // A recording can end on its own (3 minute limit, cable unplugged).
            if let recording, !recording.isRunning, !isBusy { await stopRecording() }
            try? await Task.sleep(for: .seconds(2))
        }
    }

    /// Clears the status line, including its link to the last saved file.
    func dismissStatus() {
        status = ""
        lastFile = nil
    }

    private func identified(_ listed: [Device], using adb: ADB) async -> [Device] {
        var result = listed
        for index in result.indices {
            let serial = result[index].serial
            // Remembered, so the phone is asked only once.
            if hardwareIDs[serial] == nil { hardwareIDs[serial] = await adb.hardwareID(of: serial) }
            result[index].hardwareID = hardwareIDs[serial]
        }
        return result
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
            self.toast = nil
            let task = Task { try await self.transfer(files, to: serial, using: adb) }
            self.transferTask = task
            do {
                try await task.value
            } catch where task.isCancelled {
                self.statusFile = nil
                self.status = ""
                self.toast = tr("Sending cancelled", "Envio cancelado", "Envío cancelado")
                return
            }

            let name = files[0].lastPathComponent, count = files.count
            self.statusFile = count == 1 ? name : nil
            self.status = count == 1
                ? tr("\(name) sent", "\(name) enviado", "\(name) enviado")
                : tr("\(count) files sent", "\(count) arquivos enviados", "\(count) archivos enviados")
        }
    }

    func cancelTransfer() {
        transferTask?.cancel()
    }

    private func transfer(_ files: [URL], to serial: String, using adb: ADB) async throws {
        let sizes = files.map(Transfer.size)
        transfer = Transfer(count: files.count, totalBytes: sizes.reduce(0, +))
        defer { transfer = nil }

        var sentBefore: Int64 = 0
        for (index, file) in files.enumerated() {
            try Task.checkCancellation()
            let size = sizes[index]
            transfer?.index = index
            transfer?.fileName = file.lastPathComponent
            let install = installAPKs && file.pathExtension.lowercased() == "apk"
            transfer?.isInstalling = install
            showTransferStatus()
            try await adb.send(file, to: serial, install: install) { [sentBefore] fraction in
                Task { @MainActor in
                    self.updateTransfer(index: index, sentBytes: sentBefore + Int64(fraction * Double(size)))
                }
            }
            sentBefore += size
            updateTransfer(index: index, sentBytes: sentBefore)
        }
    }

    /// Ignores updates that arrive late, after their file or the whole transfer is over.
    func updateTransfer(index: Int, sentBytes: Int64) {
        guard let current = transfer, current.index == index, sentBytes > current.sentBytes else { return }
        transfer?.sentBytes = sentBytes
        showTransferStatus()
    }

    /// Also shown in the footer, for when the Saved files tab is open.
    func showTransferStatus() {
        guard let transfer else { return }
        let name = "\(transfer.fileName) (\(transfer.index + 1)/\(transfer.count))"
        let percent = transfer.isInstalling ? "…" : " · \(Int(transfer.fraction * 100))%"
        status = (transfer.isDownload
                  ? tr("Downloading \(name)", "Baixando \(name)", "Descargando \(name)")
                  : tr("Sending \(name)", "Enviando \(name)", "Enviando \(name)")) + percent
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
            if !pairingAddress.isEmpty {
                try await self.restartingIfStuck(adb) { try await adb.pair(pairingAddress, code: code) }
            }
            if !address.isEmpty {
                try await self.restartingIfStuck(adb) { try await adb.connect(address) }
            }
            self.status = tr("Ready", "Pronto", "Listo")
            ok = true
        }
        return ok
    }

    func shutdown() async {
        cancelTransfer()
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
        statusFile = file.lastPathComponent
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
