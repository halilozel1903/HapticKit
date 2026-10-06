import Foundation
import HapticKit
import Observation

/// Plays patterns and remembers what is playing, so timelines can draw a moving playhead.
@Observable
@MainActor
final class PlaygroundModel {
    struct Playback: Equatable {
        let id = UUID()
        let patternName: String
        let start: Date
        let duration: TimeInterval
    }

    let engine: any HapticEngine
    private(set) var playback: Playback?
    /// A fixed playhead for screenshots.
    private(set) var frozen: (patternName: String, progress: Double)?

    /// The in-app "Reduce Haptics" setting, saved in user defaults.
    private(set) var reduceHaptics: Bool

    init(engine: (any HapticEngine)? = nil) {
        self.engine = engine ?? LiveHapticEngine.shared
        self.reduceHaptics = UserDefaults.standard.bool(forKey: "reduceHaptics")
    }

    var preference: HapticPreference {
        HapticPreference(reduceHaptics: reduceHaptics)
    }

    var isPlaying: Bool { playback != nil }

    func setReduceHaptics(_ reduce: Bool) {
        reduceHaptics = reduce
        UserDefaults.standard.set(reduce, forKey: "reduceHaptics")
    }

    func play(_ pattern: HapticPattern) {
        engine.play(pattern, preference: preference)
        let playback = Playback(patternName: pattern.name, start: .now, duration: max(pattern.duration, 0.1))
        self.playback = playback
        Task {
            try? await Task.sleep(for: .seconds(playback.duration + 0.15))
            if self.playback?.id == playback.id {
                self.playback = nil
            }
        }
    }

    func stop() {
        engine.stop()
        playback = nil
    }

    func freeze(_ pattern: HapticPattern, at progress: Double) {
        frozen = (pattern.name, progress)
    }

    /// Where the playhead of a pattern is at a date, or `nil` when it is not playing.
    func progress(of pattern: HapticPattern, at date: Date) -> Double? {
        if let frozen, frozen.patternName == pattern.name {
            return frozen.progress
        }
        guard let playback, playback.patternName == pattern.name else { return nil }
        return min(max(date.timeIntervalSince(playback.start) / playback.duration, 0), 1)
    }
}
