import Foundation

/// Pairing a phone over Wi-Fi with a QR code.
extension AppModel {
    /// Waits for the phone that scanned the QR code to announce itself, then pairs and connects.
    /// Returns false if it failed or the dialog was closed.
    func pairByQR(service: String, password: String) async -> Bool {
        guard let adb else { return false }
        let pairing = "_adb-tls-pairing._tcp"
        let finder = ServiceFinder(type: pairing + ".")
        // Started now, so that the phone's address is known by the time it is paired.
        let connections = ServiceFinder(type: "_adb-tls-connect._tcp.")
        defer {
            finder.stop()
            connections.stop()
        }

        var phone: FoundService?
        while phone == nil {
            if Task.isCancelled { return false }
            phone = finder.found[service]
            if phone == nil { phone = await adb.mdnsServices(ofType: pairing).first { $0.name == service } }
            if phone == nil { try? await Task.sleep(for: .seconds(1)) }
        }
        guard let phone else { return false }

        var ok = false
        await perform(tr("Pairing…", "Pareando…", "Vinculando…")) {
            try await self.restartingIfStuck(adb) { try await adb.pair(phone.address, code: password) }
            try await self.connectPaired(host: phone.host, adb: adb, finder: connections)
            self.status = tr("Phone connected", "Celular conectado", "Teléfono conectado")
            ok = true
        }
        return ok
    }

    private func connectPaired(host: String, adb: ADB, finder: ServiceFinder) async throws {
        let before = Set(devices.filter(\.isReady).map(\.serial))
        for second in 0..<20 {
            // adb usually connects by itself; connecting too soon would list the phone twice.
            let now = try await adb.devices().filter(\.isReady)
            if let new = now.first(where: { $0.isWireless && !before.contains($0.serial) }) {
                selectedSerial = new.serial
                return
            }
            if second >= 4 {
                var target = finder.found.values.first { $0.host == host }
                if target == nil {
                    target = await adb.mdnsServices(ofType: "_adb-tls-connect._tcp").first { $0.host == host }
                }
                if let target {
                    // If adb already holds this phone under its network name, keep that one.
                    if let existing = now.first(where: { $0.serial.hasPrefix(target.name + ".") }) {
                        selectedSerial = existing.serial
                    } else {
                        try await adb.connect(target.address)
                        selectedSerial = target.address
                    }
                    return
                }
            }
            try await Task.sleep(for: .seconds(1))
        }
        throw KreenError(message: tr("Paired, but the phone did not show up. Check that Wireless debugging is still on.",
                                     "Pareado, mas o celular não apareceu. Verifique se a Depuração por Wi-Fi continua ligada.",
                                     "Vinculado, pero el teléfono no apareció. Comprueba que la Depuración inalámbrica siga activada."))
    }
}
