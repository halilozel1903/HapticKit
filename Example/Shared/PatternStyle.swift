import HapticKit
import SwiftUI

/// How the example apps present a pattern: an SF Symbol, a tint and one line about how it feels.
struct PatternStyle {
    let symbol: String
    let tint: Color
    let blurb: String

    static func of(_ pattern: HapticPattern) -> PatternStyle {
        switch pattern.name {
        case "Success":
            PatternStyle(symbol: "checkmark.seal.fill", tint: .green, blurb: "Two rising taps: it worked.")
        case "Warning":
            PatternStyle(symbol: "exclamationmark.triangle.fill", tint: .orange, blurb: "Two firm taps and a fading buzz.")
        case "Error":
            PatternStyle(symbol: "xmark.octagon.fill", tint: .red, blurb: "Three hard taps and a heavy buzz.")
        case "Heartbeat":
            PatternStyle(symbol: "heart.fill", tint: .pink, blurb: "Lub-dub, three times.")
        case "Countdown Tick":
            PatternStyle(symbol: "timer", tint: .teal, blurb: "A crisp tick with a soft echo.")
        case "Level Up":
            PatternStyle(symbol: "star.fill", tint: .yellow, blurb: "Climbing taps, a swell and a bright finish.")
        case "Notification":
            PatternStyle(symbol: "bell.badge.fill", tint: .blue, blurb: "A tap and a soft wave.")
        case "Typing":
            PatternStyle(symbol: "keyboard.fill", tint: .indigo, blurb: "Light, irregular key clicks.")
        case "Rattle":
            PatternStyle(symbol: "shippingbox.fill", tint: .brown, blurb: "Like shaking a box.")
        default:
            PatternStyle(symbol: "waveform.path", tint: .purple, blurb: "Your own pattern.")
        }
    }
}

/// A rounded tile with the pattern's symbol.
struct PatternIcon: View {
    let pattern: HapticPattern
    var size: CGFloat = 36

    var body: some View {
        let style = PatternStyle.of(pattern)
        Image(systemName: style.symbol)
            .font(.system(size: size * 0.48, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(style.tint.gradient, in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .accessibilityHidden(true)
    }
}
