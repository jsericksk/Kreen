import SwiftUI

/// The phone's storage, folder by folder, to download from.
/// A click opens a folder or marks a file; each row also has its own download button.
struct PhoneFilesView: View {
    let model: AppModel
    @Binding var folder: String

    @AppStorage("phoneOrder") private var order = PhoneItem.Order.date
    @State private var items: [PhoneItem] = []
    @State private var media: [String: String] = [:]
    @State private var isLookingForMedia = false
    /// Folder waiting for a yes before it is downloaded.
    @State private var confirming: PhoneItem?
    @State private var selection: Set<PhoneItem> = []
    @State private var isLoading = true
    @State private var failure: String?
    @State private var reload = 0

    var body: some View {
        if model.selected?.isReady != true {
            ContentUnavailableView(
                tr("No phone found", "Nenhum celular encontrado", "No se encontró ningún teléfono"),
                systemImage: "iphone.slash"
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 10) {
                navigationBar
                shortcuts
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if let transfer = model.transfer {
                    TransferCard(transfer: transfer, onCancel: model.cancelTransfer)
                        .fixedSize(horizontal: false, vertical: true)
                } else if let confirming {
                    confirmationBar(confirming)
                } else if !selection.isEmpty {
                    selectionBar
                }
            }
            #if DEMO
            .onChange(of: Demo.shared.phoneSelection) { _, value in selection = value }
            .onChange(of: Demo.shared.phoneConfirming) { _, value in confirming = value }
            #endif
            .onChange(of: order) { _, value in items = PhoneItem.sorted(items, by: value) }
            .task(id: [model.selectedSerial ?? "", folder, String(reload)]) { await load() }
        }
    }

    private var navigationBar: some View {
        HStack(spacing: 8) {
            if folder != PhoneFolder.root {
                Button { open(PhoneFolder.parent(of: folder)) } label: { Image(systemName: "chevron.left") }
                    .buttonStyle(IconButtonStyle())
                    .help(tr("Back", "Voltar", "Atrás"))
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(PhoneFolder.title(of: folder))
                    .font(.headline)
                if let subtitle = PhoneFolder.subtitle(of: folder) {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(minHeight: 32)
            .lineLimit(1)
            .truncationMode(.head)
            Spacer()
            SortMenu(order: $order)
            Button { reload += 1 } label: { Image(systemName: "arrow.clockwise") }
                .buttonStyle(IconButtonStyle())
                .help(tr("Refresh", "Atualizar", "Actualizar"))
        }
    }

    private var shortcuts: some View {
        HStack(spacing: 6) {
            ForEach(PhoneFolder.shortcuts, id: \.self) { path in
                Button(PhoneFolder.title(of: path)) { open(path) }
                    .buttonStyle(PillButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var content: some View {
        if let failure {
            ContentUnavailableView(
                tr("Could not open the folder", "Não foi possível abrir a pasta", "No se pudo abrir la carpeta"),
                systemImage: "exclamationmark.triangle",
                description: Text(failure)
            )
        } else if isLoading {
            ProgressView()
        } else if items.isEmpty {
            ContentUnavailableView(tr("Empty folder", "Pasta vazia", "Carpeta vacía"), systemImage: "folder")
        } else {
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(items) { item in
                        PhoneItemRow(
                            item: item,
                            isSelected: selection.contains(item),
                            canDownload: model.canAct,
                            media: media[item.path],
                            isLookingForMedia: isLookingForMedia,
                            loadThumbnail: { await model.thumbnail(of: item, media: $0) },
                            onTap: { item.isFolder ? open(item.path) : toggle(item) },
                            onDownload: { item.isFolder ? confirming = item : download([item]) }
                        )
                    }
                }
                .padding(1)
                // Room for the scrollbar, so it does not cover the download buttons.
                .padding(.trailing, 10)
            }
            .scrollIndicators(.visible)
        }
    }

    private var selectionBar: some View {
        DownloadBar(
            message: selection.count == 1
                ? tr("1 selected", "1 selecionado", "1 seleccionado")
                : tr("\(selection.count) selected", "\(selection.count) selecionados", "\(selection.count) seleccionados"),
            canDownload: model.canAct,
            onCancel: { selection = [] },
            onDownload: { download(items.filter(selection.contains)) }
        )
    }

    private func confirmationBar(_ folder: PhoneItem) -> some View {
        DownloadBar(
            message: tr("Download the folder \u{201C}\(folder.name)\u{201D}?",
                        "Baixar a pasta \u{201C}\(folder.name)\u{201D}?",
                        "¿Descargar la carpeta \u{201C}\(folder.name)\u{201D}?"),
            isQuestion: true,
            canDownload: model.canAct,
            onCancel: { confirming = nil },
            onDownload: { download([folder]) }
        )
    }

    private func open(_ path: String) {
        guard path != folder else { return }
        selection = []
        confirming = nil
        items = []
        media = [:]
        isLookingForMedia = false
        isLoading = true
        folder = path
    }

    private func toggle(_ item: PhoneItem) {
        selection.formSymmetricDifference([item])
    }

    private func download(_ chosen: [PhoneItem]) {
        selection = []
        confirming = nil
        Task { await model.download(chosen) }
    }

    private func load() async {
        failure = nil
        var pictures: [String: String]?
        do {
            let found = try await model.contents(of: folder)
            // The folder may have changed while the phone was answering.
            guard !Task.isCancelled else { return }
            items = PhoneItem.sorted(found.items, by: order)
            selection.formIntersection(found.items)
            pictures = found.media
        } catch {
            guard !Task.isCancelled else { return }
            items = []
            pictures = [:]
            failure = error.localizedDescription
        }
        isLoading = false

        // Asked after the list is on screen, as the phone can take a while with big folders.
        if pictures == nil {
            isLookingForMedia = true
            pictures = await model.media(in: folder)
        }
        guard !Task.isCancelled else { return }
        media = pictures ?? [:]
        isLookingForMedia = false
    }
}
