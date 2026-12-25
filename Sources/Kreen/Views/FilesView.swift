import SwiftUI

/// Grid with the screenshots and videos saved so far.
/// Normally a double click opens a file and each one has its own delete button.
/// In selection mode a click only marks files (⇧-click marks a range), to delete them together.
struct FilesView: View {
    let model: AppModel

    @State private var isSelecting = false
    @State private var selection: Set<URL> = []
    /// Where a ⇧-click range starts.
    @State private var anchor: URL?
    /// Files waiting for the user to confirm they go to the Trash.
    @State private var pendingDelete: [URL] = []

    var body: some View {
        Group {
            if model.savedFiles.isEmpty {
                ContentUnavailableView(
                    tr("No files yet", "Nenhum arquivo ainda", "Todavía no hay archivos"),
                    systemImage: "photo.on.rectangle"
                )
            } else {
                VStack(spacing: 10) {
                    selectionBar
                    grid
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: model.folder) {
            // Picks up files added or removed in Finder while the list is open.
            while !Task.isCancelled {
                model.reloadFiles()
                try? await Task.sleep(for: .seconds(2))
            }
        }
        #if DEMO
        .onChange(of: Demo.shared.selecting) { _, value in isSelecting = value }
        .onChange(of: Demo.shared.selection) { _, value in selection = value }
        #endif
        .onChange(of: model.savedFiles) { _, files in
            selection.formIntersection(files.map(\.url))
            if files.isEmpty { stopSelecting() }
        }
        .confirmationDialog(deleteQuestion, isPresented: .init(
            get: { !pendingDelete.isEmpty },
            set: { if !$0 { pendingDelete = [] } }
        )) {
            Button(tr("Move to Trash", "Mover para o Lixo", "Trasladar a la Papelera"), role: .destructive) {
                model.moveToTrash(pendingDelete)
                pendingDelete = []
            }
            Button(tr("Cancel", "Cancelar", "Cancelar"), role: .cancel) {}
        }
    }

    private var deleteQuestion: String {
        let count = pendingDelete.count
        return count == 1
            ? tr("Move this file to the Trash?", "Mover este arquivo para o Lixo?", "¿Trasladar este archivo a la Papelera?")
            : tr("Move \(count) files to the Trash?", "Mover \(count) arquivos para o Lixo?",
                 "¿Trasladar \(count) archivos a la Papelera?")
    }

    private var totalText: String {
        let count = model.savedFiles.count
        return count == 1
            ? tr("1 file", "1 arquivo", "1 archivo")
            : tr("\(count) files", "\(count) arquivos", "\(count) archivos")
    }

    private var selectedText: String {
        let count = selection.count
        return count == 1
            ? tr("1 selected", "1 selecionado", "1 seleccionado")
            : tr("\(count) selected", "\(count) selecionados", "\(count) seleccionados")
    }

    private var selectionBar: some View {
        HStack(spacing: 6) {
            Text(isSelecting ? selectedText : totalText)
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer()

            if isSelecting {
                Button(tr("Select all", "Selecionar tudo", "Seleccionar todo")) {
                    selection = Set(model.savedFiles.map(\.url))
                }
                .buttonStyle(PillButtonStyle())
                .keyboardShortcut("a")
                .disabled(selection.count == model.savedFiles.count)

                Button {
                    pendingDelete = ordered(selection)
                } label: {
                    Label(tr("Delete", "Excluir", "Eliminar"), systemImage: "trash")
                }
                .buttonStyle(PillButtonStyle(prominent: true))
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(selection.isEmpty)

                Button(tr("Cancel", "Cancelar", "Cancelar"), action: stopSelecting)
                    .buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.cancelAction)
            } else {
                Button { isSelecting = true } label: {
                    Label(tr("Select", "Selecionar", "Seleccionar"), systemImage: "checkmark.circle")
                }
                .buttonStyle(PillButtonStyle())
            }
        }
        .frame(height: 28)
    }

    private var grid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)], spacing: 10) {
                ForEach(model.savedFiles) { file in
                    FileCell(
                        file: file,
                        isSelecting: isSelecting,
                        isSelected: selection.contains(file.url),
                        onSelect: { select(file.url) },
                        onDelete: { pendingDelete = [file.url] }
                    )
                }
            }
            .padding(1)
        }
        .scrollIndicators(.never)
    }

    private func select(_ url: URL) {
        let urls = model.savedFiles.map(\.url)
        if NSEvent.modifierFlags.contains(.shift), let anchor,
           let start = urls.firstIndex(of: anchor), let end = urls.firstIndex(of: url) {
            selection.formUnion(urls[min(start, end)...max(start, end)])
        } else {
            selection.formSymmetricDifference([url])
            anchor = url
        }
    }

    private func stopSelecting() {
        isSelecting = false
        selection = []
        anchor = nil
    }

    /// The selected files in the order they are shown.
    private func ordered(_ urls: Set<URL>) -> [URL] {
        model.savedFiles.map(\.url).filter(urls.contains)
    }
}
