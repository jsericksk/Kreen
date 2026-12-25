import SwiftUI

/// Secondary text that wraps instead of being cut off.
func instructions(_ text: String) -> some View {
    Text(text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
}
