import QuickLook
import SwiftUI

/// The main window: header, tabs and status line.
struct ContentView: View {
    @Bindable var model: AppModel
    @State private var showingWiFi = false
    @State private var tab = Tab.controls
    /// Kept here so the folder stays open when switching tabs.
    @State private var phoneFolder = PhoneFolder.root

    enum Tab: CaseIterable {
        case controls, browse, files

        var title: String {
            switch self {
            case .controls: tr("Phone", "Celular", "Teléfono")
            case .browse: tr("Browse", "Explorar", "Explorar")
            case .files: tr("Saved files", "Arquivos salvos", "Guardados")
            }
        }

        var icon: String {
            switch self {
            case .controls: "iphone.gen3"
            case .browse: "folder"
            case .files: "photo.on.rectangle"
            }
        }
    }

    var body: some View {
        running
            .quickLookPreview($model.preview)
            .sheet(isPresented: $showingWiFi) { WiFiSheet(model: model) }
            .alert(tr("Something went wrong", "Algo deu errado", "Algo salió mal"), isPresented: .init(
                get: { model.errorMessage != nil && !showingWiFi },
                set: { if !$0 { model.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.errorMessage ?? "")
            }
    }

    // The body is split up because, as one expression, the compiler gives up on the demo build.
    private var running: some View {
        #if DEMO
        window
            .overlay { DemoCursor() }
            .onChange(of: Demo.shared.tab) { _, value in tab = value }
            .onChange(of: Demo.shared.wifi) { _, value in showingWiFi = value }
            .onChange(of: Demo.shared.phoneFolder) { _, value in phoneFolder = value }
            .task { await Demo.shared.run(model) }
        #else
        window.task { await model.watchDevices() }
        #endif
    }

    private var window: some View {
        screen
            // Rebuilds every text when the language changes.
            .id(model.language)
            .padding(.horizontal, 18)
            .padding(.bottom, 16)
            .padding(.top, 4)
            .frame(minWidth: 420, maxWidth: .infinity, minHeight: 488, maxHeight: .infinity)
            .background(Backdrop())
            .overlay(alignment: .bottom) {
                Toast(message: $model.toast)
                    .padding(.bottom, 44)
            }
            .tint(Theme.accent)
    }

    private var screen: some View {
        VStack(spacing: 14) {
            if model.showingSettings {
                SettingsView(model: model)
                if hasFooter { footer }
            } else if model.adb == nil {
                ContentUnavailableView(
                    tr("adb not found", "adb não encontrado", "adb no encontrado"),
                    systemImage: "exclamationmark.triangle",
                    description: Text(tr("Install the Android SDK Platform-Tools with Android Studio.",
                                         "Instale o Android SDK Platform-Tools pelo Android Studio.",
                                         "Instala Android SDK Platform-Tools con Android Studio."))
                )
            } else {
                header
                tabBar
                switch tab {
                case .controls:
                    PhoneView(model: model, showingWiFi: $showingWiFi)
                case .browse:
                    PhoneFilesView(model: model, folder: $phoneFolder)
                case .files:
                    FilesView(model: model)
                }
                // Left out when it has nothing to say, so it does not leave a gap at the bottom.
                if hasFooter { footer }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 0) {
                Text("Kreen").font(.system(size: 20, weight: .bold, design: .rounded))
                Text(tr("Your Android on the Mac", "Seu Android no Mac", "Tu Android en el Mac"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button { showingWiFi = true } label: { Image(systemName: "wifi") }
                .buttonStyle(IconButtonStyle())
                .help(tr("Connect over Wi-Fi", "Conectar por Wi-Fi", "Conectar por Wi-Fi"))
            Button { model.showingSettings = true } label: { Image(systemName: "gearshape") }
                .buttonStyle(IconButtonStyle())
                .help(tr("Settings", "Ajustes", "Ajustes"))
        }
    }

    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases, id: \.self) { item in
                Button {
                    withAnimation(.snappy(duration: 0.2)) { tab = item }
                } label: {
                    Label(item.title, systemImage: item.icon)
                        .lineLimit(1)
                        .font(.callout.weight(.medium))
                        .foregroundStyle(tab == item ? .white : .secondary)
                        .frame(maxWidth: .infinity, minHeight: 28)
                        .background {
                            if tab == item {
                                Capsule().fill(Theme.accent)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .card(radius: 17)
    }

    private var statusText: AttributedString {
        var text = AttributedString(model.status)
        if let name = model.statusFile, let range = text.range(of: name) {
            // White and heavier, not red: red reads as an error.
            text[range].foregroundColor = .primary
            text[range].font = .system(size: 14, weight: .semibold)
        }
        return text
    }

    private var hasFooter: Bool {
        model.isBusy || !model.status.isEmpty || model.lastFile != nil
    }

    private var footer: some View {
        HStack(spacing: 8) {
            if model.isBusy {
                ProgressView().controlSize(.small)
            }
            Text(statusText)
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundStyle(.secondary)
            // A running task keeps its message; only finished ones can be dismissed.
            if !model.isBusy, !model.isRecording, !model.status.isEmpty {
                Button {
                    model.dismissStatus()
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(DismissButtonStyle())
                .help(tr("Dismiss", "Fechar", "Cerrar"))
            }
            Spacer()
            if let file = model.lastFile {
                Button(tr("Show in Finder", "Mostrar no Finder", "Mostrar en Finder")) {
                    NSWorkspace.shared.activateFileViewerSelecting([file])
                }
                .buttonStyle(.link)
            }
        }
        .font(.system(size: 14))
        .frame(height: 24)
    }
}
