import QuickLookThumbnailing
import SwiftUI

/// One file of the grid: thumbnail, date, size, and its delete button or selection mark.
struct FileCell: View {
    let file: SavedFile
    let isSelecting: Bool
    let isSelected: Bool
    let onSelect: () -> Void
    let onDelete: () -> Void

    @State private var thumbnail: NSImage?

    var body: some View {
        Hovering { hovering in
            VStack(spacing: 10) {
                ZStack {
                    if let thumbnail {
                        Image(nsImage: thumbnail)
                            .resizable()
                            .scaledToFit()
                            .clipShape(.rect(cornerRadius: 6))
                            .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                    } else {
                        Image(systemName: isVideo ? "film" : "photo").font(.largeTitle).foregroundStyle(.secondary)
                    }
                    if isVideo && !isSelecting {
                        Image(systemName: "play.circle.fill")
                            .font(.title)
                            .foregroundStyle(.white, .black.opacity(0.55))
                    }
                }
                .frame(height: 130)
                .frame(maxWidth: .infinity)

                footer
            }
            .padding(12)
            .card(radius: 12, highlighted: hovering)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.accent, lineWidth: 2)
                }
            }
            .contentShape(Rectangle())
            // While selecting, a click only marks the file and never opens it.
            .onTapGesture(count: isSelecting ? 1 : 2) {
                if isSelecting { onSelect() } else { open() }
            }
            .overlay(alignment: .topTrailing) {
                if isSelecting {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18))
                        .foregroundStyle(.white, isSelected ? Theme.accent : .white)
                        .padding(8)
                        .allowsHitTesting(false)
                }
            }
        }
        .help(file.url.lastPathComponent)
        .contextMenu {
            if !isSelecting {
                Button(tr("Open", "Abrir", "Abrir")) { open() }
                Button(tr("Show in Finder", "Mostrar no Finder", "Mostrar en Finder")) {
                    NSWorkspace.shared.activateFileViewerSelecting([file.url])
                }
                Divider()
                Button(tr("Move to Trash", "Mover para o Lixo", "Trasladar a la Papelera"), role: .destructive,
                       action: onDelete)
            }
        }
        .draggable(file.url)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .task(id: file.url) {
            let request = QLThumbnailGenerator.Request(
                fileAt: file.url, size: CGSize(width: 220, height: 220), scale: 2, representationTypes: .thumbnail)
            thumbnail = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage
        }
    }

    private var isVideo: Bool { file.url.pathExtension.lowercased() == "mp4" }

    /// Date and size on the left, delete button on the right.
    private var footer: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(file.date.formatted(.dateTime.day().month().hour().minute().locale(Language.current.locale)))
                    .font(.caption.weight(.medium))
                Text(ByteCountFormatter.string(fromByteCount: Int64(file.size), countStyle: .file))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            if !isSelecting { deleteButton }
        }
        // Same height with or without the button, so cards do not move between modes.
        .frame(height: 30)
    }

    private var deleteButton: some View {
        Button(action: onDelete) {
            Hovering { hovering in
                Image(systemName: "trash")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(hovering ? .white : .secondary)
                    .frame(width: 28, height: 28)
                    .background(hovering ? Theme.accent : Theme.neutral, in: .circle)
            }
        }
        .buttonStyle(.plain)
        .help(tr("Move to Trash", "Mover para o Lixo", "Trasladar a la Papelera"))
        .accessibilityLabel(tr("Delete", "Excluir", "Eliminar"))
    }

    private func open() {
        NSWorkspace.shared.open(file.url)
    }
}
