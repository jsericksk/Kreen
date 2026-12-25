import Foundation

/// Brings a paired phone back by itself, restarting adb if adb is what is stuck.
extension AppModel {
    /// Called while no phone is ready. Bonjour is the Mac's own, so it sees the phone
    /// even when the adb server has stopped seeing the network.
    func reconnect(using adb: ADB) async {
        guard !isBusy, !connectFinder.found.isEmpty else {
            phoneSeenSince = nil
            return
        }
        let since = phoneSeenSince ?? .now
        phoneSeenSince = since
        // adb usually connects on its own; acting at once would list the phone twice.
        guard Date.now.timeIntervalSince(since) > 4,
              Date.now.timeIntervalSince(lastReconnect) > 10 else { return }
        lastReconnect = .now

        for phone in connectFinder.found.values {
            do {
                try await restartingIfStuck(adb) {
                    // A restarted server may have connected by itself; a second connect would list the phone twice.
                    guard try await !adb.devices().contains(where: \.isReady) else { return }
                    try await adb.connect(phone.address)
                }
                return
            } catch {
                // A phone that was never paired also lands here, so only a blocked network is worth telling.
                if ADB.isUnreachable(error) {
                    status = tr("macOS is blocking adb. Check Privacy & Security → Local Network.",
                                "O macOS está bloqueando o adb. Veja Privacidade e Segurança → Rede Local.",
                                "macOS está bloqueando adb. Revisa Privacidad y seguridad → Red local.")
                }
            }
        }
    }

    /// Runs an adb command and, if the server cannot reach a phone it should, restarts it and tries once more.
    func restartingIfStuck(_ adb: ADB, _ command: () async throws -> Void) async throws {
        do {
            try await command()
        } catch {
            // Restarting drops every connection, so never do it while a phone is in use, nor in a loop.
            guard ADB.isUnreachable(error),
                  !devices.contains(where: \.isReady),
                  Date.now.timeIntervalSince(lastRestart) > 120 else { throw error }
            lastRestart = .now
            status = tr("Restarting adb…", "Reiniciando o adb…", "Reiniciando adb…")
            try await adb.restartServer()
            // Time for the new server to find the phones on its own.
            try await Task.sleep(for: .seconds(3))
            try await command()
            status = tr("Phone connected", "Celular conectado", "Teléfono conectado")
        }
    }
}
