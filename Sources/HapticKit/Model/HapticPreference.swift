import Foundation

/// How much haptic feedback the user wants. iOS has no public "reduce haptics" setting, so offer one in your app
/// (or derive it from your own settings) and pass it in; every engine and the SwiftUI modifiers respect it.
///
/// ```swift
/// @AppStorage("reduceHaptics") private var reduceHaptics = false
///
/// ContentView()
///     .hapticPreference(HapticPreference(reduceHaptics: reduceHaptics))
/// ```
public enum HapticPreference: String, CaseIterable, Hashable, Sendable {
    /// Patterns play as written.
    case full
    /// Patterns play gentler: half the strength, rumbles shortened to a short constant buzz, and taps that
    /// follow each other closely thinned out. See ``HapticPattern/reduced()``.
    case reduced
    /// No haptics at all.
    case off

    /// `.reduced` when the user asked for fewer haptics, otherwise `.full`.
    public init(reduceHaptics: Bool) {
        self = reduceHaptics ? .reduced : .full
    }
}

extension HapticPattern {
    /// How much a reduced pattern is scaled down.
    public static let reducedIntensityScale = 0.5
    /// The longest rumble a reduced pattern keeps.
    public static let reducedMaximumRumble: TimeInterval = 0.15
    /// Taps closer than this to the previous one are dropped from a reduced pattern.
    public static let reducedMinimumTapSpacing: TimeInterval = 0.15

    /// The pattern to play for a preference: itself, ``reduced()``, or `nil` when haptics are off.
    public func adjusted(for preference: HapticPreference) -> HapticPattern? {
        switch preference {
        case .full: self
        case .reduced: reduced()
        case .off: nil
        }
    }

    /// A gentler version with the same timing: every haptic at half strength, rumbles cut to at most 150 ms of
    /// constant vibration (the rest becomes silence), and taps within 150 ms of the previous tap left out.
    public func reduced() -> HapticPattern {
        var result: [HapticStep] = []
        var time: TimeInterval = 0
        var lastTap: TimeInterval?
        for step in flattenedSteps {
            switch step {
            case .tap(let intensity, let sharpness):
                if let lastTap, time - lastTap < Self.reducedMinimumTapSpacing - 1e-9 {
                    result.append(.pause(HapticStep.tapLength))
                } else {
                    result.append(.tap(intensity: intensity * Self.reducedIntensityScale, sharpness: sharpness))
                    lastTap = time
                }
            case .rumble(let duration, let intensity, let sharpness):
                let length = HapticStep.sanitized(duration)
                let kept = min(length, Self.reducedMaximumRumble)
                if kept > 0 {
                    let strength = intensity.average * Self.reducedIntensityScale
                    result.append(.rumble(duration: kept, intensity: .constant(strength), sharpness: sharpness))
                }
                if length > kept {
                    result.append(.pause(length - kept))
                }
            case .pause, .repeated:
                result.append(step)
            }
            time += step.duration
        }
        return HapticPattern(name, steps: result, systemFeedback: systemFeedback, watchHaptic: watchHaptic)
    }
}
