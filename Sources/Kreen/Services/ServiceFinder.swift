import Foundation

/// Finds services announced on the local network using the Mac's own Bonjour.
/// Must be used from the main thread, where its callbacks arrive.
final class ServiceFinder: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
    private let browser = NetServiceBrowser()
    private var resolving: [NetService] = []
    private(set) var found: [String: FoundService] = [:]

    init(type: String) {
        super.init()
        browser.delegate = self
        browser.searchForServices(ofType: type, inDomain: "local.")
    }

    func stop() {
        browser.stop()
        resolving.forEach { $0.stop() }
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        resolving.append(service)
        service.delegate = self
        service.resolve(withTimeout: 10)
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {
        found[service.name] = nil
    }

    func netServiceDidResolveAddress(_ service: NetService) {
        guard let host = service.addresses?.lazy.compactMap(Self.ipv4).first else { return }
        found[service.name] = FoundService(name: service.name, host: host, port: service.port)
    }

    private static func ipv4(_ data: Data) -> String? {
        data.withUnsafeBytes { bytes in
            guard let address = bytes.baseAddress?.assumingMemoryBound(to: sockaddr.self),
                  address.pointee.sa_family == sa_family_t(AF_INET) else { return nil }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(address, socklen_t(data.count), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0
            else { return nil }
            return String(cString: host)
        }
    }
}
