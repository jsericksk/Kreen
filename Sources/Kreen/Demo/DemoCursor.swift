#if DEMO
import SwiftUI

/// A drawn mouse pointer, with a ring on each click and the file being dragged.
struct DemoCursor: View {
    @Bindable var demo = Demo.shared
    @State private var pulse: CGFloat = 1

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            Circle().stroke(.white.opacity(Double(1 - pulse) * 0.9), lineWidth: 2)
                .frame(width: 44 * pulse, height: 44 * pulse)
                .position(demo.cursor)
            if let name = demo.dragging {
                Label(name, systemImage: "film")
                    .font(.system(size: 12, weight: .medium))
                    .padding(8)
                    .background(Color(white: 0.22), in: .rect(cornerRadius: 8))
                    .fixedSize()
                    .position(x: demo.cursor.x - 40, y: demo.cursor.y + 30)
            }
            Image(nsImage: NSCursor.arrow.image)
                .resizable()
                .frame(width: 24, height: 33)
                .position(x: demo.cursor.x + 7, y: demo.cursor.y + 12)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onChange(of: demo.ripple) {
            pulse = 0.2
            withAnimation(.easeOut(duration: 0.45)) { pulse = 1 }
        }
    }
}
#endif
