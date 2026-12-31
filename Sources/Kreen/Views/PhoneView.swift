import SwiftUI

/// The selected phone and what can be done with it.
struct PhoneView: View {
    @Bindable var model: AppModel
    @Binding var showingWiFi: Bool
    @State private var isDropTarget = false
    @State private var isHovered = false

    var body: some View {
        VStack(spacing: 14) {
            deviceCard
            actions
            if let transfer = model.transfer {
                TransferCard(transfer: transfer, onCancel: model.cancelTransfer)
            } else {
                dropArea
            }
        }
        #if DEMO
        .onChange(of: Demo.shared.dropHover) { _, value in isDropTarget = value }
        #endif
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
        Button(action: chooseFiles) { dropLabel }
            .buttonStyle(.plain)
            .disabled(!model.canAct)
            .onHover { isHovered = $0 }
            .scaleEffect(isDropTarget ? 1.01 : 1)
            .animation(.snappy(duration: 0.2), value: isDropTarget)
            .animation(.easeOut(duration: 0.15), value: isHovered)
            .dropDestination(for: URL.self) { urls, _ in
                guard model.canAct else { return false }
                Task { await model.send(urls) }
                return true
            } isTargeted: { isDropTarget = $0 }
    }

    private var dropLabel: some View {
        VStack(spacing: 8) {
            Image(systemName: isDropTarget ? "arrow.down" : "arrow.up")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(isDropTarget ? Theme.accent : Theme.neutral, in: .circle)
                .padding(.bottom, 2)
            Text(isDropTarget
                 ? tr("Drop to send", "Solte para enviar", "Suelta para enviar")
                 : tr("Select or drag files to send to the phone",
                      "Selecione ou arraste arquivos para enviar ao celular",
                      "Selecciona o arrastra archivos para enviarlos al teléfono"))
                .font(.headline)
                .multilineTextAlignment(.center)
            Text(model.installAPKs
                 ? tr("They go to Download. APKs are installed.",
                      "Vão para Download. APKs são instalados.",
                      "Van a Download. Los APK se instalan.")
                 : tr("They go to Download.", "Vão para Download.", "Van a Download."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 120, maxHeight: .infinity)
        .background(isDropTarget ? Theme.accent.opacity(0.14) : .white.opacity(isHighlighted ? 0.05 : 0.02),
                    in: .rect(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(isDropTarget ? Theme.accent : .white.opacity(isHighlighted ? 0.32 : 0.18),
                              style: StrokeStyle(lineWidth: isDropTarget ? 2 : 1.2, dash: [7, 5]))
        }
        // The empty space around the text must be clickable too.
        .contentShape(.rect(cornerRadius: 16))
        .opacity(model.canAct ? 1 : 0.45)
    }

    private var isHighlighted: Bool { isHovered && model.canAct }

    private func chooseFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.prompt = tr("Send", "Enviar", "Enviar")
        panel.begin { response in
            guard response == .OK else { return }
            let files = panel.urls
            Task { await model.send(files) }
        }
    }
}
