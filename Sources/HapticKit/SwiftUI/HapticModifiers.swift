#if canImport(SwiftUI)
import SwiftUI

private struct HapticEngineKey: EnvironmentKey {
    static let defaultValue: (any HapticEngine)? = nil
}

private struct HapticPreferenceKey: EnvironmentKey {
    static let defaultValue: HapticPreference = .full
}

extension EnvironmentValues {
    /// The engine `.haptic(_:trigger:)` plays with. `nil` means ``LiveHapticEngine/shared``.
    public var hapticEngine: (any HapticEngine)? {
        get { self[HapticEngineKey.self] }
        set { self[HapticEngineKey.self] = newValue }
    }

    /// The user's haptic preference, respected by `.haptic(_:trigger:)`.
    public var hapticPreference: HapticPreference {
        get { self[HapticPreferenceKey.self] }
        set { self[HapticPreferenceKey.self] = newValue }
    }
}

/// Which haptic `.haptic(_:trigger:playback:)` plays.
public enum HapticPlayback: Hashable, Sendable {
    /// The custom pattern when the device supports it, otherwise the pattern's system feedback.
    case automatic
    /// Always the custom pattern.
    case custom
    /// The pattern's ``HapticPattern/systemFeedback`` through `sensoryFeedback`, when it has one; otherwise the
    /// custom pattern.
    case system
}

extension HapticSystemFeedback {
    /// The SwiftUI `SensoryFeedback` for this style.
    public var sensoryFeedback: SensoryFeedback {
        switch self {
        case .success: .success
        case .warning: .warning
        case .error: .error
        case .selection: .selection
        case .increase: .increase
        case .decrease: .decrease
        case .start: .start
        case .stop: .stop
        case .lightImpact: .impact(weight: .light)
        case .mediumImpact: .impact(weight: .medium)
        case .heavyImpact: .impact(weight: .heavy)
        }
    }
}

extension HapticPattern {
    /// The closest SwiftUI `SensoryFeedback`, for `.sensoryFeedback(_:trigger:)`; `nil` for patterns without a
    /// system equivalent, such as ``heartbeat``.
    public var sensoryFeedback: SensoryFeedback? {
        systemFeedback?.sensoryFeedback
    }
}

extension View {
    /// Plays a pattern every time `trigger` changes, like `sensoryFeedback(_:trigger:)`.
    ///
    /// ```swift
    /// Button("Save") { saveCount += 1 }
    ///     .haptic(.success, trigger: saveCount)
    /// ```
    ///
    /// Respects the environment's ``HapticPreference`` and plays on the environment's ``HapticEngine``.
    public func haptic<Trigger: Equatable>(
        _ pattern: HapticPattern,
        trigger: Trigger,
        playback: HapticPlayback = .automatic
    ) -> some View {
        modifier(HapticTriggerModifier(trigger: trigger, playback: playback) { _, _ in pattern })
    }

    /// Plays the pattern the closure returns every time `trigger` changes; return `nil` for none.
    ///
    /// ```swift
    /// .haptic(trigger: score) { old, new in new > old ? .levelUp : nil }
    /// ```
    public func haptic<Trigger: Equatable>(
        trigger: Trigger,
        playback: HapticPlayback = .automatic,
        _ pattern: @escaping (_ oldValue: Trigger, _ newValue: Trigger) -> HapticPattern?
    ) -> some View {
        modifier(HapticTriggerModifier(trigger: trigger, playback: playback, pattern: pattern))
    }

    /// Sets the engine `.haptic(_:trigger:)` plays with, for example a ``RecordingHapticEngine`` in previews.
    public func hapticEngine(_ engine: any HapticEngine) -> some View {
        environment(\.hapticEngine, engine)
    }

    /// Sets the haptic preference for this view and its children.
    public func hapticPreference(_ preference: HapticPreference) -> some View {
        environment(\.hapticPreference, preference)
    }
}

private struct HapticTriggerModifier<Trigger: Equatable>: ViewModifier {
    let trigger: Trigger
    let playback: HapticPlayback
    let pattern: (Trigger, Trigger) -> HapticPattern?

    @Environment(\.hapticEngine) private var environmentEngine
    @Environment(\.hapticPreference) private var preference

    func body(content: Content) -> some View {
        let engine: any HapticEngine = environmentEngine ?? LiveHapticEngine.shared
        let currentPreference = self.preference
        let currentPlayback = self.playback
        let makePattern = self.pattern
        let supportsHaptics = engine.supportsHaptics
        content
            .onChange(of: trigger) { oldValue, newValue in
                guard let resolved = makePattern(oldValue, newValue) else { return }
                let system = HapticTriggerModifier.systemFeedback(
                    for: resolved, playback: currentPlayback, supportsHaptics: supportsHaptics, preference: currentPreference
                )
                // The system feedback is played by `sensoryFeedback` below.
                guard system == nil else { return }
                engine.play(resolved, preference: currentPreference)
            }
            .sensoryFeedback(trigger: trigger) { oldValue, newValue in
                guard let resolved = makePattern(oldValue, newValue) else { return nil }
                return HapticTriggerModifier.systemFeedback(
                    for: resolved, playback: currentPlayback, supportsHaptics: supportsHaptics, preference: currentPreference
                )
            }
    }

    /// The system feedback to play instead of the custom pattern, or `nil` to play the pattern.
    nonisolated static func systemFeedback(
        for pattern: HapticPattern,
        playback: HapticPlayback,
        supportsHaptics: Bool,
        preference: HapticPreference
    ) -> SensoryFeedback? {
        guard preference != .off, let feedback = pattern.sensoryFeedback else { return nil }
        switch playback {
        case .custom: return nil
        case .system: return feedback
        case .automatic: return supportsHaptics ? nil : feedback
        }
    }
}
#endif
