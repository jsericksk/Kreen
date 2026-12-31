import SwiftUI

/// Bottom bar of the Browse tab, to download what was picked or to give up.
struct DownloadBar: View {
    let message: String
    /// A question stands out in a panel of its own.
    var isQuestion = false
    let canDownload: Bool
    let onCancel: () -> Void
    let onDownload: () -> Void

    var body: some View {
        if isQuestion {
            content
                .padding(10)
                .card(radius: 12)
        } else {
            content
        }
    }

    private var content: some View {
        HStack(spacing: 6) {
            Text(message)
                .font(isQuestion ? .callout.weight(.medium) : .callout)
                .foregroundStyle(isQuestion ? .primary : .secondary)
                .lineLimit(2)
                .truncationMode(.middle)
            Spacer()
            Button(tr("Cancel", "Cancelar", "Cancelar"), action: onCancel)
                .buttonStyle(PillButtonStyle())
                .keyboardShortcut(.cancelAction)
            Button(action: onDownload) {
                Label(tr("Download", "Baixar", "Descargar"), systemImage: "arrow.down")
            }
            .buttonStyle(PillButtonStyle(prominent: true))
            .disabled(!canDownload)
        }
    }
}
