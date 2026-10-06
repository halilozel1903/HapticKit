import Foundation

/// A haptic pattern: taps, pauses and rumbles in a row, described once and played on iPhone and Apple Watch.
///
/// ```swift
/// let knock = HapticPattern("Knock") {
///     Tap(.sharp, intensity: 0.8)
///     Pause(0.08)
///     Rumble(duration: 0.3, intensity: .ramp(0.2...1))
/// }
/// ```
///
/// A pattern is a plain value: compile it to Core Haptics with ``coreHapticsDescription()``, to a sequence of
/// Apple Watch haptics with ``watchHapticSequence(minimumSpacing:usesSystemHaptic:)``, or play it with a
/// ``HapticEngine``.
public struct HapticPattern: Hashable, Sendable, Identifiable {
    /// A display name. Also the `id`, so give patterns shown in one list different names.
    public var name: String
    /// The steps as written, repeats included.
    public var steps: [HapticStep]
    /// The closest system feedback, used for `sensoryFeedback` interop.
    public var systemFeedback: HapticSystemFeedback?
    /// The system haptic Apple Watch plays instead of the step sequence, when set.
    public var watchHaptic: WatchHaptic?

    public var id: String { name }

    /// Creates a pattern with the DSL.
    /// - Parameters:
    ///   - name: A display name.
    ///   - systemFeedback: The closest system feedback, if any.
    ///   - watchHaptic: A system haptic for Apple Watch. Defaults to the one matching `systemFeedback`.
    public init(
        _ name: String = "Custom",
        systemFeedback: HapticSystemFeedback? = nil,
        watchHaptic: WatchHaptic? = nil,
        @HapticPatternBuilder _ content: () -> [HapticStep]
    ) {
        self.init(name, steps: content(), systemFeedback: systemFeedback, watchHaptic: watchHaptic)
    }

    /// Creates a pattern from steps.
    public init(
        _ name: String,
        steps: [HapticStep],
        systemFeedback: HapticSystemFeedback? = nil,
        watchHaptic: WatchHaptic? = nil
    ) {
        self.name = name
        self.steps = steps
        self.systemFeedback = systemFeedback
        self.watchHaptic = watchHaptic ?? systemFeedback?.watchHaptic
    }

    /// How long the pattern takes, trailing pauses included.
    public var duration: TimeInterval {
        steps.reduce(0) { $0 + $1.duration }
    }

    /// The steps with every repeat written out.
    public var flattenedSteps: [HapticStep] {
        steps.flatMap(\.flattened)
    }

    /// The haptics on the timeline, in time order. Pauses and silent rumbles leave no event.
    public var events: [HapticEvent] {
        var events: [HapticEvent] = []
        var time: TimeInterval = 0
        for step in flattenedSteps {
            switch step {
            case .tap(let intensity, let sharpness):
                let value = HapticStep.unit(intensity)
                if value > 0 {
                    events.append(HapticEvent(kind: .tap, time: time, duration: 0, intensity: .constant(value), sharpness: sharpness))
                }
            case .rumble(let duration, let intensity, let sharpness):
                let length = HapticStep.sanitized(duration)
                if length > 0, intensity.peak > 0 {
                    events.append(HapticEvent(kind: .rumble, time: time, duration: length, intensity: intensity, sharpness: sharpness))
                }
            case .pause, .repeated:
                break
            }
            time += step.duration
        }
        return events
    }

    /// The number of taps.
    public var tapCount: Int {
        events.filter { $0.kind == .tap }.count
    }

    /// The number of rumbles.
    public var rumbleCount: Int {
        events.filter { $0.kind == .rumble }.count
    }

    /// A short description such as `"4 taps · 1 rumble · 0.62 s"`, used as the accessibility value of timelines.
    public var summary: String {
        var parts: [String] = []
        let taps = tapCount
        let rumbles = rumbleCount
        if taps > 0 { parts.append("\(taps) \(taps == 1 ? "tap" : "taps")") }
        if rumbles > 0 { parts.append("\(rumbles) \(rumbles == 1 ? "rumble" : "rumbles")") }
        if parts.isEmpty { parts.append("Silent") }
        parts.append("\(HapticCodeFormatter.number(duration)) s")
        return parts.joined(separator: " · ")
    }
}

extension HapticPattern: HapticPatternElement {
    /// Lets a pattern be used inside another one: `HapticPattern { HapticPattern.success; Pause(0.3) }`.
    public var hapticSteps: [HapticStep] { steps }
}
