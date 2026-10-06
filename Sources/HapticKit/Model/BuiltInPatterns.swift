import Foundation

extension HapticPattern {
    /// Two rising taps: something worked.
    public static let success = HapticPattern("Success", systemFeedback: .success) {
        Tap(.sharp, intensity: 0.6)
        Pause(0.08)
        Tap(.crisp, intensity: 1)
    }

    /// Two firm taps and a short fading rumble: careful.
    public static let warning = HapticPattern("Warning", systemFeedback: .warning) {
        Tap(.medium, intensity: 0.9)
        Pause(0.1)
        Tap(.medium, intensity: 0.9)
        Pause(0.1)
        Rumble(duration: 0.2, intensity: .ramp(from: 0.7, to: 0.1), sharpness: .dull)
    }

    /// Three hard taps and a heavy buzz that dies away: it failed.
    public static let error = HapticPattern("Error", systemFeedback: .error) {
        Repeat(3) {
            Tap(.sharp, intensity: 1)
            Pause(0.05)
        }
        Rumble(duration: 0.3, intensity: .ramp(from: 0.9, to: 0), sharpness: .dull)
    }

    /// Lub-dub, three times.
    public static let heartbeat = HapticPattern("Heartbeat") {
        Repeat(3) {
            Tap(.dull, intensity: 1)
            Rumble(duration: 0.12, intensity: .ramp(from: 0.6, to: 0), sharpness: .soft)
            Pause(0.06)
            Tap(.dull, intensity: 0.65)
            Pause(0.5)
        }
    }

    /// One crisp tick with a soft echo, for timers and countdowns.
    public static let countdownTick = HapticPattern("Countdown Tick", systemFeedback: .selection) {
        Tap(.crisp, intensity: 0.55)
        Pause(0.04)
        Tap(.soft, intensity: 0.2)
    }

    /// Three climbing taps, a swell and a bright finish.
    public static let levelUp = HapticPattern("Level Up", systemFeedback: .increase) {
        Tap(.medium, intensity: 0.4)
        Pause(0.06)
        Tap(.medium, intensity: 0.6)
        Pause(0.06)
        Tap(.sharp, intensity: 0.8)
        Pause(0.06)
        Rumble(duration: 0.35, intensity: .ramp(0.3...1), sharpness: .sharp)
        Tap(.crisp, intensity: 1)
    }

    /// A tap followed by a soft wave that rises and settles.
    public static let notification = HapticPattern("Notification", watchHaptic: .notification) {
        Tap(.sharp, intensity: 0.9)
        Pause(0.1)
        Rumble(duration: 0.3, intensity: .curve([0.2, 0.8, 0.5, 0.15]), sharpness: .medium)
    }

    /// Light, irregular key clicks.
    public static let typing = HapticPattern("Typing") {
        Tap(.crisp, intensity: 0.35)
        Pause(0.07)
        Tap(.crisp, intensity: 0.3)
        Pause(0.12)
        Tap(.crisp, intensity: 0.45)
        Pause(0.05)
        Tap(.crisp, intensity: 0.3)
        Pause(0.14)
        Tap(.crisp, intensity: 0.4)
    }

    /// A quick burst of hard taps and a jittery rumble, like shaking a box.
    public static let rattle = HapticPattern("Rattle") {
        Repeat(5) {
            Tap(.sharp, intensity: 0.8)
            Pause(0.03)
        }
        Rumble(duration: 0.25, intensity: .curve([1, 0.3, 0.75, 0.2, 0.5, 0]), sharpness: .crisp)
    }

    /// Every built-in pattern, in a sensible order for a list.
    public static let builtIns: [HapticPattern] = [
        .success, .warning, .error, .heartbeat, .countdownTick, .levelUp, .notification, .typing, .rattle,
    ]

    /// A pattern that feels like a system feedback style.
    public init(_ feedback: HapticSystemFeedback) {
        switch feedback {
        case .success:
            self = .success
        case .warning:
            self = .warning
        case .error:
            self = .error
        case .selection:
            self = HapticPattern("Selection", systemFeedback: .selection) { Tap(.crisp, intensity: 0.45) }
        case .increase:
            self = HapticPattern("Increase", systemFeedback: .increase) {
                Tap(.medium, intensity: 0.5)
                Pause(0.06)
                Tap(.sharp, intensity: 0.9)
            }
        case .decrease:
            self = HapticPattern("Decrease", systemFeedback: .decrease) {
                Tap(.sharp, intensity: 0.9)
                Pause(0.06)
                Tap(.medium, intensity: 0.5)
            }
        case .start:
            self = HapticPattern("Start", systemFeedback: .start) {
                Rumble(duration: 0.12, intensity: .ramp(0.3...1), sharpness: .medium)
                Tap(.sharp, intensity: 1)
            }
        case .stop:
            self = HapticPattern("Stop", systemFeedback: .stop) {
                Tap(.sharp, intensity: 1)
                Rumble(duration: 0.12, intensity: .ramp(from: 1, to: 0.3), sharpness: .medium)
            }
        case .lightImpact:
            self = HapticPattern("Light Impact", systemFeedback: .lightImpact) { Tap(.medium, intensity: 0.4) }
        case .mediumImpact:
            self = HapticPattern("Medium Impact", systemFeedback: .mediumImpact) { Tap(.medium, intensity: 0.7) }
        case .heavyImpact:
            self = HapticPattern("Heavy Impact", systemFeedback: .heavyImpact) { Tap(.dull, intensity: 1) }
        }
    }
}
