import SwiftUI

/// Dialog to connect a phone over Wi-Fi.
struct WiFiSheet: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var method = Method.qr
    @State private var address = ""
    @State private var pairingAddress = ""
    @State private var code = ""

    private enum Method { case qr, manual }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(tr("Connect over Wi-Fi", "Conectar por Wi-Fi", "Conectar por Wi-Fi")).font(.headline)

            Picker("", selection: $method) {
                Text("QR code").tag(Method.qr)
                Text(tr("Code or address", "Código ou endereço", "Código o dirección")).tag(Method.manual)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            switch method {
            case .qr: QRPairingView(model: model) { dismiss() }
            case .manual: manualFields
            }

            if let error = model.errorMessage {
                Text(error).foregroundStyle(.red).textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                if model.isBusy { ProgressView().controlSize(.small) }
                Spacer()
                Button(tr("Cancel", "Cancelar", "Cancelar"), role: .cancel) { dismiss() }
                    .buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.cancelAction)
                if method == .manual { connectButton }
            }
        }
        .padding(16)
        .frame(width: 380)
        .background(Theme.background)
        .tint(Theme.accent)
        .onChange(of: method) { model.errorMessage = nil }
        .onDisappear { model.errorMessage = nil }
    }

    @ViewBuilder private var manualFields: some View {
        instructions(tr("On the phone: Developer options → Wireless debugging.",
                        "No celular: Opções do desenvolvedor → Depuração por Wi-Fi.",
                        "En el teléfono: Opciones para desarrolladores → Depuración inalámbrica."))

        sectionTitle(tr("First time only (Pair with code)",
                        "Só na primeira vez (Parear com código)",
                        "Solo la primera vez (Vincular con código)"))
        field(tr("Pairing IP:Port", "IP:Porta de pareamento", "IP:Puerto de vinculación"),
              example: "192.168.0.10:37123", text: $pairingAddress)
        field(tr("6-digit code", "Código de 6 dígitos", "Código de 6 dígitos"),
              example: "123456", text: $code)

        sectionTitle(tr("Connection", "Conexão", "Conexión"))
        field(tr("IP:Port", "IP:Porta", "IP:Puerto"), example: "192.168.0.10:41555", text: $address)
    }

    private var connectButton: some View {
        Button(tr("Connect", "Conectar", "Conectar")) {
            model.errorMessage = nil
            Task {
                if await model.connect(address: trimmed(address),
                                       pairingAddress: trimmed(pairingAddress),
                                       code: trimmed(code)) {
                    dismiss()
                }
            }
        }
        .buttonStyle(PillButtonStyle(prominent: true))
        .keyboardShortcut(.defaultAction)
        .disabled(model.isBusy || (address.isEmpty && (pairingAddress.isEmpty || code.isEmpty)))
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title).font(.subheadline.bold()).padding(.top, 4)
    }

    /// The label sits above the field, so long translations never push the form out of the dialog.
    private func field(_ label: String, example: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
            TextField(label, text: text, prompt: Text(verbatim: example))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
        }
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespaces)
    }
}
