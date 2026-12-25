import Foundation

struct FoundService: Equatable {
    let name: String
    let host: String
    let port: Int

    var address: String { "\(host):\(port)" }
}
