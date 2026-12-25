import SwiftUI

/// Large button with a round icon, used for the main actions.
struct ActionCard: View {
    let title: String
    let hint: String
    let icon: String
    let fill: Color
    var recordingStart: Date?
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Hovering { hovering in
                VStack(spacing: 7) {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(fill, in: .circle)
                        .scaleEffect(hovering && isEnabled ? 1.08 : 1)
                    Text(title).font(.callout.weight(.semibold))
                    Group {
                        if let recordingStart {
                            Text(recordingStart, style: .timer).foregroundStyle(Theme.accent).monospacedDigit()
                        } else {
                            Text(hint).foregroundStyle(.tertiary)
                        }
                    }
                    .font(.caption)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .card(highlighted: hovering && isEnabled)
                .overlay {
                    if recordingStart != nil {
                        RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.accent, lineWidth: 1.5)
                    }
                }
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityLabel(title)
    }
}
