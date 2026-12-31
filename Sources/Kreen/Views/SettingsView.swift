import SwiftUI

/// Language, save folder, and what happens after a capture or with an APK.
struct SettingsView: View {
    @Bindable var model: AppModel

    var body: some View {
        VStack(spacing: 14) {
            header
            ScrollView {
                sections
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button { model.showingSettings = false } label: { Image(systemName: "chevron.left") }
                .buttonStyle(IconButtonStyle())
                .keyboardShortcut(.cancelAction)
                .help(tr("Back", "Voltar", "Volver"))
            Text(tr("Settings", "Ajustes", "Ajustes"))
                .font(.system(size: 20, weight: .bold, design: .rounded))
            Spacer()
        }
        // As tall as the main header, so the content does not jump.
        .frame(height: 42)
    }

    private var sections: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingsSection(title: tr("Language", "Idioma", "Idioma")) {
                HStack(spacing: 4) {
                    ForEach(Language.allCases) { language in
                        languageButton(language)
                    }
                }
                .padding(4)
            }

            SettingsSection(title: tr("Save captures and downloads to",
                                      "Salvar capturas e downloads em",
                                      "Guardar capturas y descargas en")) {
                folderRow
            }

            SettingsSection(title: tr("After capturing", "Depois de capturar", "Después de capturar")) {
                Toggle(isOn: $model.showPreview) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tr("Show the screenshot or video", "Mostrar a screenshot ou o vídeo",
                                "Mostrar la captura o el video"))
                        Text(tr("Opens a preview as soon as it is saved.", "Abre uma prévia assim que for salvo.",
                                "Abre una vista previa al guardarlo."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .toggleStyle(.switch)
                .padding(14)
            }

            SettingsSection(title: tr("When sending files", "Ao enviar arquivos", "Al enviar archivos")) {
                Toggle(isOn: $model.installAPKs) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tr("Install APKs", "Instalar APKs", "Instalar los APK"))
                        Text(tr("When off, they are only copied to Download.",
                                "Desligado, eles são apenas copiados para Download.",
                                "Desactivado, solo se copian a Download."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .toggleStyle(.switch)
                .padding(14)
            }
        }
    }

    private func languageButton(_ language: Language) -> some View {
        let selected = model.language == language
        return Button {
            model.language = language
        } label: {
            Text(language.name)
                .font(.callout.weight(.medium))
                .foregroundStyle(selected ? .white : .secondary)
                .frame(maxWidth: .infinity, minHeight: 28)
                .background(selected ? Theme.accent : .clear, in: .rect(cornerRadius: 9))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var folderRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "folder.fill")
                .font(.system(size: 16))
                .frame(width: 36, height: 36)
                .background(Theme.neutral, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(model.folder.lastPathComponent).font(.headline)
                Text((model.folder.path as NSString).abbreviatingWithTildeInPath)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .truncationMode(.middle)
            .help(model.folder.path)
            Spacer(minLength: 8)
            if model.folder.path != AppModel.defaultFolder.path {
                Button { model.folder = AppModel.defaultFolder } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .buttonStyle(IconButtonStyle())
                .help(tr("Use the default folder", "Usar a pasta padrão", "Usar la carpeta predeterminada"))
            }
            Button(tr("Choose…", "Escolher…", "Elegir…")) { chooseFolder() }
                .buttonStyle(PillButtonStyle())
        }
        .padding(12)
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.directoryURL = model.folder
        panel.prompt = tr("Choose", "Escolher", "Elegir")
        if panel.runModal() == .OK, let url = panel.url { model.folder = url }
    }
}

private struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
            content.card()
        }
    }
}
