import SwiftUI

/// Window background: near black, with a faint red glow at the top.
struct Backdrop: View {
    var body: some View {
        ZStack {
            Theme.background
            RadialGradient(colors: [Theme.accent.opacity(0.10), .clear], center: .top, startRadius: 0, endRadius: 360)
        }
        .ignoresSafeArea()
    }
}

extension View {
    /// A raised panel.
    func card(radius: CGFloat = 14, highlighted: Bool = false) -> some View {
        background(Color.primary.opacity(highlighted ? 0.10 : 0.05), in: .rect(cornerRadius: radius))
            .overlay {
                RoundedRectangle(cornerRadius: radius).strokeBorder(Color.primary.opacity(highlighted ? 0.18 : 0.08))
            }
    }
}

/// Small round-cornered button for the header.
struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Hovering { hovering in
            configuration.label
                .font(.system(size: 14, weight: .medium))
                .frame(width: 32, height: 32)
                .card(radius: 9, highlighted: hovering)
                .opacity(configuration.isPressed ? 0.6 : 1)
        }
    }
}

/// Small round button that closes a message.
struct DismissButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Hovering { hovering in
            configuration.label
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(hovering ? .white : .secondary)
                .frame(width: 20, height: 20)
                .background(hovering ? Theme.accent : .white.opacity(0.07), in: .circle)
                .overlay { Circle().strokeBorder(Color.white.opacity(hovering ? 0 : 0.10)) }
                .contentShape(Circle())
                .opacity(configuration.isPressed ? 0.6 : 1)
        }
    }
}

/// Rounded text button for toolbars. The prominent one is filled with the accent color.
struct PillButtonStyle: ButtonStyle {
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        Pill(configuration: configuration, prominent: prominent)
    }

    private struct Pill: View {
        let configuration: Configuration
        let prominent: Bool
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            Hovering { hovering in
                configuration.label
                    .font(.callout.weight(.medium))
                    .lineLimit(1)
                    .padding(.horizontal, 13)
                    .frame(height: 28)
                    .background(background(hovering: hovering && isEnabled), in: .capsule)
                    .overlay { Capsule().strokeBorder(Color.white.opacity(prominent ? 0 : 0.09)) }
                    .contentShape(Capsule())
                    .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.4)
            }
        }

        private func background(hovering: Bool) -> Color {
            if prominent { return Theme.accent.opacity(hovering ? 0.85 : 1) }
            return .white.opacity(hovering ? 0.12 : 0.06)
        }
    }
}

/// Gives its content to the caller together with whether the pointer is over it.
struct Hovering<Content: View>: View {
    @ViewBuilder let content: (Bool) -> Content
    @State private var hovering = false

    var body: some View {
        content(hovering)
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.15), value: hovering)
    }
}
