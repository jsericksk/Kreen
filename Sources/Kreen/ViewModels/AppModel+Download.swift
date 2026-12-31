import Foundation

/// Copying files from the phone to the save folder.
extension AppModel {
    func download(_ items: [PhoneItem]) async {
        guard let adb, let serial = selectedSerial, canAct, !items.isEmpty else { return }
        await perform(tr("Downloading…", "Baixando…", "Descargando…")) {
            self.toast = nil
            var saved: [URL] = []
            let task = Task {
                try await self.receive(items, from: serial, using: adb) { saved.append($0) }
            }
            self.transferTask = task
            do {
                try await task.value
            } catch where task.isCancelled {
                self.statusFile = nil
                self.status = ""
                self.toast = tr("Download cancelled", "Download cancelado", "Descarga cancelada")
                self.reloadFiles()
                return
            }

            self.lastFile = saved.last
            self.reloadFiles()
            let name = saved.first?.lastPathComponent ?? "", count = saved.count
            self.statusFile = count == 1 ? name : nil
            self.status = count == 1
                ? tr("\(name) downloaded", "\(name) baixado", "\(name) descargado")
                : tr("\(count) items downloaded", "\(count) itens baixados", "\(count) elementos descargados")
        }
    }

    private func receive(_ items: [PhoneItem], from serial: String, using adb: ADB,
                         onSaved: (URL) -> Void) async throws {
        var sizes: [Int64] = []
        for item in items { sizes.append(try await adb.size(of: item, on: serial)) }
        transfer = Transfer(count: items.count, totalBytes: sizes.reduce(0, +), isDownload: true)
        defer { transfer = nil }

        let manager = FileManager.default
        var receivedBefore: Int64 = 0
        for (index, item) in items.enumerated() {
            try Task.checkCancellation()
            let size = sizes[index]
            transfer?.index = index
            transfer?.fileName = item.name
            showTransferStatus()

            // adb writes into a hidden folder first, so a cancelled download leaves nothing half done behind.
            let partial = folder.appendingPathComponent(".kreen-download-\(UUID().uuidString)", isDirectory: true)
            try manager.createDirectory(at: partial, withIntermediateDirectories: true)
            defer { try? manager.removeItem(at: partial) }

            try await adb.pull(item.path, into: partial, from: serial) { [receivedBefore] fraction in
                Task { @MainActor in
                    self.updateTransfer(index: index, sentBytes: receivedBefore + Int64(fraction * Double(size)))
                }
            }
            let destination = Self.freeName(for: item.name, in: folder)
            try manager.moveItem(at: partial.appendingPathComponent(item.name), to: destination)
            onSaved(destination)
            receivedBefore += size
            updateTransfer(index: index, sentBytes: receivedBefore)
        }
    }

    /// "photo.jpg", then "photo 2.jpg": a download never replaces a file.
    static func freeName(for name: String, in folder: URL) -> URL {
        var url = folder.appendingPathComponent(name)
        let base = (name as NSString).deletingPathExtension, ext = (name as NSString).pathExtension
        var number = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = folder.appendingPathComponent(ext.isEmpty ? "\(base) \(number)" : "\(base) \(number).\(ext)")
            number += 1
        }
        return url
    }
}
