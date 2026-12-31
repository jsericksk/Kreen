import Foundation

extension Int64 {
    /// A size to show. Zero is written here because the system spells it "Zero kB" or "0 byte".
    var fileSize: String {
        self == 0 ? "0 kB" : formatted(.byteCount(style: .file).locale(Language.current.locale))
    }
}
