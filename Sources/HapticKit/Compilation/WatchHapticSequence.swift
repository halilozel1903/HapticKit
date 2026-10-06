import Foundation

/// A pattern compiled for Apple Watch: system haptics at fixed times. Apple Watch has no Core Haptics, so
/// `WKInterfaceDevice.play(_:)` is called once per step.
public struct WatchHapticSequence: Hashable, Sendable {
    /// One `WKInterfaceDevice.play(_:)` call.
    public struct Step: Hashable, Sendable {
        /// Seconds from the start of the pattern.
        public let time: TimeInterval
        public let haptic: WatchHaptic

        public init(time: TimeInterval, haptic: WatchHaptic) {
            self.time = time
            self.haptic = haptic
        }
    }

    public let steps: [Step]
    /// The length of the pattern, trailing pauses included.
    public let duration: TimeInterval
}

extension HapticPattern {
    /// The shortest time between two watch haptics; closer ones are dropped because the Taptic Engine merges them.
    public static let watchMinimumSpacing: TimeInterval = 0.1
    /// How often a rumble pulses on Apple Watch.
    public static let watchRumblePulseInterval: TimeInterval = 0.12
    /// Rumble pulses weaker than this are left out.
    public static let watchRumbleThreshold = 0.15

    /// Compiles the pattern for Apple Watch.
    ///
    /// - When `usesSystemHaptic` is `true` and the pattern has a ``watchHaptic`` (every built-in pattern with a
    ///   system equivalent does), the sequence is that one haptic.
    /// - Otherwise taps become `.click` (below half strength) or `.start`, and rumbles pulse every 120 ms with the
    ///   envelope's strength at that moment. Steps closer than `minimumSpacing` to the previous one are dropped.
    public func watchHapticSequence(
        minimumSpacing: TimeInterval = HapticPattern.watchMinimumSpacing,
        usesSystemHaptic: Bool = true
    ) -> WatchHapticSequence {
        if usesSystemHaptic, let watchHaptic {
            return WatchHapticSequence(steps: [.init(time: 0, haptic: watchHaptic)], duration: duration)
        }

        var candidates: [WatchHapticSequence.Step] = []
        for event in events {
            switch event.kind {
            case .tap:
                candidates.append(.init(time: event.time, haptic: Self.watchHaptic(forIntensity: event.peakIntensity)))
            case .rumble:
                var offset: TimeInterval = 0
                while offset < event.duration - 1e-9 {
                    let strength = event.intensity.value(at: offset / event.duration)
                    if strength >= Self.watchRumbleThreshold {
                        candidates.append(.init(time: event.time + offset, haptic: Self.watchHaptic(forIntensity: strength)))
                    }
                    offset += Self.watchRumblePulseInterval
                }
            }
        }

        var steps: [WatchHapticSequence.Step] = []
        let spacing = HapticStep.sanitized(minimumSpacing)
        for candidate in candidates.sorted(by: { $0.time < $1.time }) {
            if let last = steps.last, candidate.time - last.time < spacing - 1e-9 {
                continue
            }
            steps.append(candidate)
        }
        return WatchHapticSequence(steps: steps, duration: duration)
    }

    /// `.click` below half strength, `.start` from there.
    static func watchHaptic(forIntensity intensity: Double) -> WatchHaptic {
        intensity < 0.5 ? .click : .start
    }
}
