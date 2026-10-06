import Foundation
#if os(iOS) && canImport(CoreHaptics)
import CoreHaptics
#endif
#if os(watchOS)
import WatchKit
#endif

/// The engine that plays patterns on the device.
///
/// - On iPhone it compiles patterns to Core Haptics and plays them with a `CHHapticEngine`, started on demand
///   (with auto shutdown) and recreated after the haptic server resets.
/// - On Apple Watch it plays the pattern's ``WatchHapticSequence`` with `WKInterfaceDevice`, step by step.
/// - Elsewhere it does nothing and ``supportsHaptics`` is `false`.
@MainActor
public final class LiveHapticEngine: HapticEngine {
    /// One engine for the whole app, used by the SwiftUI modifiers unless you set `.hapticEngine(_:)`.
    public static let shared = LiveHapticEngine()

    #if os(iOS) && canImport(CoreHaptics)
    private var engine: CHHapticEngine?
    private var player: (any CHHapticPatternPlayer)?
    #elseif os(watchOS)
    private var playback: Task<Void, Never>?
    /// Passed to ``HapticPattern/watchHapticSequence(minimumSpacing:usesSystemHaptic:)``.
    public var usesSystemWatchHaptics = true
    #endif

    public init() {}

    public var supportsHaptics: Bool {
        #if os(iOS) && canImport(CoreHaptics)
        return CHHapticEngine.capabilitiesForHardware().supportsHaptics
        #elseif os(watchOS)
        return true
        #else
        return false
        #endif
    }

    public func play(_ pattern: HapticPattern) {
        #if os(iOS) && canImport(CoreHaptics)
        guard supportsHaptics else { return }
        let description = pattern.coreHapticsDescription()
        guard !description.events.isEmpty else { return }
        do {
            try startPlayer(for: description)
        } catch {
            // The haptic server may have stopped or reset the engine: try once more with a fresh one.
            engine = nil
            player = nil
            try? startPlayer(for: description)
        }
        #elseif os(watchOS)
        let sequence = pattern.watchHapticSequence(usesSystemHaptic: usesSystemWatchHaptics)
        playback?.cancel()
        guard !sequence.steps.isEmpty else { return }
        playback = Task { @MainActor in
            let clock = ContinuousClock()
            let start = clock.now
            for step in sequence.steps {
                if step.time > 0 {
                    try? await clock.sleep(until: start.advanced(by: .seconds(step.time)), tolerance: .milliseconds(5))
                }
                if Task.isCancelled { return }
                WKInterfaceDevice.current().play(step.haptic.wkHapticType)
            }
        }
        #endif
    }

    public func stop() {
        #if os(iOS) && canImport(CoreHaptics)
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
        #elseif os(watchOS)
        playback?.cancel()
        playback = nil
        #endif
    }

    #if os(iOS) && canImport(CoreHaptics)
    private func startPlayer(for description: CoreHapticsDescription) throws {
        let engine = try runningEngine()
        try? player?.stop(atTime: CHHapticTimeImmediate)
        let player = try engine.makePlayer(with: description.makeHapticPattern())
        try player.start(atTime: CHHapticTimeImmediate)
        self.player = player
    }

    private func runningEngine() throws -> CHHapticEngine {
        if let engine {
            // Cheap when it is already running; restarts it after an auto shutdown.
            try engine.start()
            return engine
        }
        let engine = try CHHapticEngine()
        engine.playsHapticsOnly = true
        engine.isAutoShutdownEnabled = true
        try engine.start()
        self.engine = engine
        return engine
    }
    #endif
}
