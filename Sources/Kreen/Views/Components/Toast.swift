import SwiftUI

/// A short notice over the window that goes away by itself.
struct Toast: View {
    @Binding var message: String?

    var body: some View {
        ZStack {
            if let message {
                Text(message)
                    .font(.system(size: 14, weight: .medium))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Color(white: 0.16), in: .capsule)
                    .overlay { Capsule().strokeBorder(Color.white.opacity(0.12)) }
                    .shadow(color: .black.opacity(0.5), radius: 10, y: 4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task {
                        // Cancelled when the toast is replaced, which must not dismiss the new one.
                        guard (try? await Task.sleep(for: .seconds(3))) != nil else { return }
                        self.message = nil
                    }
            }
        }
        .animation(.snappy(duration: 0.25), value: message)
    }
}
