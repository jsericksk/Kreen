import CoreImage.CIFilterBuiltins
import SwiftUI

/// Shows the QR code and waits for the phone to scan it.
struct QRPairingView: View {
    let model: AppModel
    let onConnected: () -> Void

    // A new name and password each time the QR code is shown.
    @State private var service = "kreen-" + randomText(6)
    @State private var password = randomText(10)
    @State private var attempt = 0

    var body: some View {
        VStack(spacing: 8) {
            instructions(tr("On the phone: Developer options → Wireless debugging → Pair device with QR code.",
                            "No celular: Opções do desenvolvedor → Depuração por Wi-Fi → Parear com código QR.",
                            "En el teléfono: Opciones para desarrolladores → Depuración inalámbrica → Vincular con código QR."))
                .frame(maxWidth: .infinity, alignment: .leading)

            if let image = Self.qrImage("WIFI:T:ADB;S:\(service);P:\(password);;") {
                Image(nsImage: image)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 150, height: 150)
                    .padding(10)
                    .background(.white, in: .rect(cornerRadius: 8))
            }

            if model.errorMessage == nil {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(model.isBusy
                         ? tr("Pairing…", "Pareando…", "Vinculando…")
                         : tr("Waiting for the phone to scan…", "Aguardando o celular ler o código…",
                              "Esperando que el teléfono lea el código…"))
                }
                .font(.callout)
            } else {
                Button(tr("Try again", "Tentar de novo", "Reintentar")) {
                    model.errorMessage = nil
                    attempt += 1
                }
                .buttonStyle(PillButtonStyle())
            }
        }
        .frame(maxWidth: .infinity)
        #if !DEMO
        .task(id: attempt) {
            if await model.pairByQR(service: service, password: password) { onConnected() }
        }
        #endif
    }

    private static func randomText(_ length: Int) -> String {
        let characters = "abcdefghijkmnpqrstuvwxyz23456789"
        return String((0..<length).map { _ in characters.randomElement()! })
    }

    private static func qrImage(_ text: String) -> NSImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage,
              let image = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return NSImage(cgImage: image, size: output.extent.size)
    }
}
