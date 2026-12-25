import Foundation

extension ADB {
    /// adb's own discovery, used as a fallback for Bonjour.
    func mdnsServices(ofType type: String) async -> [FoundService] {
        let output = (try? await run(["mdns", "services"])) ?? ""
        return output.split(whereSeparator: \.isNewline).compactMap { line in
            let columns = line.split(separator: "\t").map { $0.trimmingCharacters(in: .whitespaces) }
            guard columns.count == 3, columns[1].hasPrefix(type) else { return nil }
            let address = columns[2].split(separator: ":")
            guard address.count == 2, let port = Int(address[1]) else { return nil }
            return FoundService(name: columns[0], host: String(address[0]), port: port)
        }
    }
}
