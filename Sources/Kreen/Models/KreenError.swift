import Foundation

struct KreenError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
