import Foundation

/// Plays haptic patterns. Use ``LiveHapticEngine`` in the app and ``RecordingHapticEngine`` in tests and previews.
@MainActor
public protocol HapticEngine: AnyObject, Sendable {
    /// `false` when the device cannot play custom haptics (an iPad, the simulator, a Mac).
    var supportsHaptics: Bool { get }
    /// Plays a pattern, interrupting the one playing.
    func play(_ pattern: HapticPattern)
    /// Stops the pattern playing, if any.
    func stop()
}

extension HapticEngine {
    /// Plays the pattern adjusted for the user's preference: as written, reduced, or not at all.
    public func play(_ pattern: HapticPattern, preference: HapticPreference) {
        guard let adjusted = pattern.adjusted(for: preference) else { return }
        play(adjusted)
    }
}

/// An engine that plays nothing and remembers every call, for unit tests, previews and screenshots.
///
/// ```swift
/// let engine = RecordingHapticEngine()
/// engine.play(.success, preference: .reduced)
/// #expect(engine.played == [HapticPattern.success.reduced()])
/// ```
@MainActor
public final class RecordingHapticEngine: HapticEngine {
    /// Every pattern played, oldest first, after the preference was applied.
    public private(set) var played: [HapticPattern] = []
    /// How many times ``stop()`` was called.
    public private(set) var stopCount = 0
    public var supportsHaptics: Bool

    public init(supportsHaptics: Bool = true) {
        self.supportsHaptics = supportsHaptics
    }

    /// The pattern played last.
    public var lastPlayed: HapticPattern? { played.last }

    public func play(_ pattern: HapticPattern) {
        played.append(pattern)
    }

    public func stop() {
        stopCount += 1
    }

    /// Forgets everything recorded.
    public func reset() {
        played.removeAll()
        stopCount = 0
    }
}
