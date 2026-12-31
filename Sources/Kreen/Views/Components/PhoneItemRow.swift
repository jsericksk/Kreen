import SwiftUI

/// One file or folder of the phone.
struct PhoneItemRow: View {
    let item: PhoneItem
    let isSelected: Bool
    let canDownload: Bool
    /// Address of its picture on the phone, for photos and videos.
    let media: String?
    /// The phone has not said yet which files have a picture.
    let isLookingForMedia: Bool
    let loadThumbnail: @MainActor (String) async -> NSImage?
    let onTap: () -> Void
    let onDownload: () -> Void

    @State private var thumbnail: NSImage?
    @State private var hasNoThumbnail = false

    var body: some View {
        Hovering { hovering in
            HStack(spacing: 10) {
                leading
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.name)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Button(action: onDownload) { Image(systemName: "arrow.down") }
                    .buttonStyle(IconButtonStyle())
                    .disabled(!canDownload)
                    .opacity(canDownload ? 1 : 0.4)
                    .help(tr("Download", "Baixar", "Descargar"))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .card(radius: 10, highlighted: hovering || isSelected)
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
        }
        .help(item.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .task(id: media) {
            guard let media, thumbnail == nil else { return }
            let loaded = await loadThumbnail(media)
            guard !Task.isCancelled else { return }
            thumbnail = loaded
            hasNoThumbnail = loaded == nil
        }
    }

    /// The picture or an icon, with a check mark over it once selected.
    private var leading: some View {
        ZStack {
            if let thumbnail {
                Image(nsImage: thumbnail)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 40, height: 40)
                if item.kind == .video {
                    Image(systemName: "play.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.white)
                        .shadow(color: .black, radius: 2)
                }
            } else if isLoadingThumbnail {
                Theme.neutral
                ProgressView().controlSize(.small)
            } else {
                Theme.neutral
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
            }
            if isSelected {
                Theme.accent.opacity(thumbnail == nil ? 1 : 0.8)
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: 40, height: 40)
        .clipShape(.rect(cornerRadius: 8))
    }

    private var isLoadingThumbnail: Bool {
        if media != nil { return !hasNoThumbnail }
        return isLookingForMedia && (item.kind == .photo || item.kind == .video)
    }

    private var icon: String {
        switch item.kind {
        case .folder: "folder.fill"
        case .photo: "photo"
        case .video: "film"
        case .audio: "music.note"
        case .other: "doc"
        }
    }

    private var detail: String {
        let date = item.date.formatted(.dateTime.day().month().year().locale(Language.current.locale))
        return item.isFolder ? date : "\(date) · \(item.size.fileSize)"
    }
}
