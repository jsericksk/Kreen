import SwiftUI

/// Picks the order of the phone's files, showing the current one.
struct SortMenu: View {
    @Binding var order: PhoneItem.Order

    var body: some View {
        Menu {
            Picker(label, selection: $order) {
                ForEach(PhoneItem.Order.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            Label(order.title, systemImage: "arrow.up.arrow.down")
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(PillButtonStyle())
        .fixedSize()
        .help(label)
    }

    private var label: String { tr("Sort by", "Ordenar por", "Ordenar por") }
}
