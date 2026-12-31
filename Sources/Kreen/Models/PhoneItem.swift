import Foundation

/// A file or folder in the phone's storage.
struct PhoneItem: Identifiable, Hashable {
    let name: String
    let path: String
    let isFolder: Bool
    let size: Int64
    let date: Date

    var id: String { path }

    enum Kind {
        case folder, photo, video, audio, other
    }

    var kind: Kind {
        if isFolder { return .folder }
        let type = (name as NSString).pathExtension.lowercased()
        if SavedFile.videoTypes.union(["mkv", "webm"]).contains(type) { return .video }
        if SavedFile.types.contains(type) { return .photo }
        return ["mp3", "m4a", "ogg", "wav", "flac", "opus"].contains(type) ? .audio : .other
    }

    enum Order: String, CaseIterable {
        case date, name

        var title: String {
            switch self {
            case .date: tr("Date", "Data", "Fecha")
            case .name: tr("Name", "Nome", "Nombre")
            }
        }
    }

    /// Folders first, then files; each group newest first or by name.
    static func sorted(_ items: [PhoneItem], by order: Order) -> [PhoneItem] {
        items.sorted { first, second in
            if first.isFolder != second.isFolder { return first.isFolder }
            if order == .date, first.date != second.date { return first.date > second.date }
            return first.name.localizedStandardCompare(second.name) == .orderedAscending
        }
    }
}
