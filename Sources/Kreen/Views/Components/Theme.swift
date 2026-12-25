import SwiftUI

/// Black and red, with neutral grays for everything that is not the main action.
enum Theme {
    static let accent = Color(red: 0.72, green: 0.15, blue: 0.18)
    static let background = Color(red: 0.055, green: 0.055, blue: 0.063)
    /// Circles behind icons.
    static let neutral = Color.white.opacity(0.09)
}
