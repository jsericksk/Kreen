import SwiftUI

/// Progress of the files going to or coming from the phone.
struct TransferCard: View {
    let transfer: Transfer
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            // Cancel sits beside the names, so the card fits the smallest window with room to spare.
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.title3.weight(.semibold))
                    Text(transfer.count > 1
                         ? "\(transfer.fileName) (\(transfer.index + 1)/\(transfer.count))"
                         : transfer.fileName)
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                        .truncationMode(.middle)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

                Button(tr("Cancel", "Cancelar", "Cancelar"), action: onCancel)
                    .buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.cancelAction)
                    .fixedSize()
            }

            if transfer.isInstalling {
                ProgressView()
                    .progressViewStyle(.linear)
            } else {
                ProgressView(value: transfer.fraction)
                HStack {
                    Text("\(Int(transfer.fraction * 100))%")
                        .fontWeight(.semibold)
                    Spacer()
                    Text(detail)
                        .foregroundStyle(.secondary)
                }
                .font(.system(size: 14))
                .monospacedDigit()
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 120, maxHeight: .infinity)
        .card()
    }

    private var title: String {
        if transfer.isDownload {
            return tr("Downloading to the Mac", "Baixando para o Mac", "Descargando al Mac")
        }
        return transfer.isInstalling
            ? tr("Installing…", "Instalando…", "Instalando…")
            : tr("Sending to the phone", "Enviando para o celular", "Enviando al teléfono")
    }

    private var detail: String {
        let sent = transfer.sentBytes.fileSize
        let total = transfer.totalBytes.fileSize
        let amount = tr("\(sent) of \(total)", "\(sent) de \(total)", "\(sent) de \(total)")
        guard let seconds = transfer.secondsLeft else { return amount }
        let time = seconds < 60 ? "\(seconds) s" : "\(seconds / 60) min \(seconds % 60) s"
        return amount + " · " + tr("\(time) left", "faltam \(time)", "quedan \(time)")
    }
}
