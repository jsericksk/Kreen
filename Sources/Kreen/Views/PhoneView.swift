import SwiftUI

/// The selected phone and what can be done with it.
struct PhoneView: View {
    @Bindable var model: AppModel
    @Binding var showingWiFi: Bool
    @State private var isDropTarget = false

    var body: some View {
        VStack(spacing: 14) {
            deviceCard
            actions
            if let transfer = model.transfer {
                TransferCard(transfer: transfer)
            } else {
                dropArea
            }
        }
    }

    private var deviceCard: some View {
        HStack(spacing: 12) {
            Image(systemName: model.selected?.isWireless == true ? "wifi" : "cable.connector")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(Theme.neutral, in: .circle)

            VStack(alignment: .leading, spacing: 2) {
                if let device = model.selected {
                    Text(device.model).font(.headline)
                    HStack(spacing: 5) {
                        Circle().fill(device.isReady ? .green : .orange).frame(width: 7, height: 7)
                        Text(state(of: device)).font(.caption).foregroundStyle(.secondary)
                    }
                } else {
                    Text(tr("No phone found", "Nenhum celular encontrado", "No se encontró ningún teléfono"))
                        .font(.headline)
                    Text(tr("Plug in the USB cable or connect over Wi-Fi.",
                            "Ligue o cabo USB ou conecte por Wi-Fi.",
                            "Conecta el cable USB o usa Wi-Fi."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()

            if model.devices.count > 1 {
                Menu(tr("Switch", "Trocar", "Cambiar")) {
                    Picker("", selection: $model.selectedSerial) {
                        ForEach(model.devices) { device in
                            Text("\(device.model) (\(link(of: device)))").tag(Optional(device.serial))
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.inline)
                }
                .fixedSize()
                .disabled(model.isRecording || model.isBusy)
            } else if model.devices.isEmpty {
                Button { showingWiFi = true } label: {
                    Label(tr("Connect", "Conectar", "Conectar"), systemImage: "wifi")
                }
                .buttonStyle(PillButtonStyle(prominent: true))
            }
        }
        .padding(12)
        .card()
    }

    private func link(of device: Device) -> String {
        device.isWireless ? "Wi-Fi" : "USB"
    }

    private func state(of device: Device) -> String {
        switch device.state {
        case "device": tr("Connected over", "Conectado por", "Conectado por") + " " + link(of: device)
        case "unauthorized": tr("Allow it on the phone", "Autorize no celular", "Autorízalo en el teléfono")
        default: "Offline"
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            ActionCard(title: tr("Screenshot", "Screenshot", "Captura"), hint: "⌘S", icon: "camera.fill",
                       fill: Theme.neutral) {
                Task { await model.takeScreenshot() }
            }
            .disabled(!model.canAct)
            .keyboardShortcut("s")

            ActionCard(
                title: model.isRecording ? tr("Stop", "Parar", "Detener") : tr("Record", "Gravar", "Grabar"),
                hint: "⌘R",
                icon: model.isRecording ? "stop.fill" : "record.circle",
                fill: Theme.accent,
                recordingStart: model.recordingStart
            ) {
                if model.isRecording {
                    Task { await model.stopRecording() }
                } else {
                    model.startRecording()
                }
            }
            .disabled(model.isRecording ? model.isBusy : !model.canAct)
            .keyboardShortcut("r")

            ActionCard(title: tr("Mirror", "Espelhar", "Duplicar"), hint: "⌘E", icon: "iphone.gen3",
                       fill: Theme.neutral) {
                model.openMirror()
            }
            .disabled(!model.canAct || model.scrcpy == nil)
            .keyboardShortcut("e")
            .help(model.scrcpy == nil
                  ? tr("Install scrcpy: brew install scrcpy", "Instale o scrcpy: brew install scrcpy", "Instala scrcpy: brew install scrcpy")
                  : tr("Open the phone screen", "Abrir a tela do celular", "Abrir la pantalla del teléfono"))
        }
    }

    private var dropArea: some View {
        VStack(spacing: 8) {
            Image(systemName: isDropTarget ? "arrow.down" : "arrow.up")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(isDropTarget ? Theme.accent : Theme.neutral, in: .circle)
                .padding(.bottom, 2)
            Text(isDropTarget
                 ? tr("Drop to send", "Solte para enviar", "Suelta para enviar")
                 : tr("Drag files here to send them to the phone",
                      "Arraste arquivos para enviar ao celular",
                      "Arrastra archivos para enviarlos al teléfono"))
                .font(.headline)
                .multilineTextAlignment(.center)
            Text(tr("They go to Download. APKs are installed.",
                    "Vão para Download. APKs são instalados.",
                    "Van a Download. Los APK se instalan."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 120, maxHeight: .infinity)
        .background(isDropTarget ? Theme.accent.opacity(0.14) : .white.opacity(0.02), in: .rect(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(isDropTarget ? Theme.accent : .white.opacity(0.18),
                              style: StrokeStyle(lineWidth: isDropTarget ? 2 : 1.2, dash: [7, 5]))
        }
        .scaleEffect(isDropTarget ? 1.01 : 1)
        .opacity(model.canAct ? 1 : 0.45)
        .animation(.snappy(duration: 0.2), value: isDropTarget)
        .dropDestination(for: URL.self) { urls, _ in
            guard model.canAct else { return false }
            Task { await model.send(urls) }
            return true
        } isTargeted: { isDropTarget = $0 }
    }
}
