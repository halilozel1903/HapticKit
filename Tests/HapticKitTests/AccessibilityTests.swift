import Testing
@testable import HapticKit

struct AccessibilityTests {
    @Test func preferenceFromSetting() {
        #expect(HapticPreference(reduceHaptics: true) == .reduced)
        #expect(HapticPreference(reduceHaptics: false) == .full)
    }

    @Test func adjustedForPreference() {
        #expect(HapticPattern.success.adjusted(for: .full) == HapticPattern.success)
        #expect(HapticPattern.success.adjusted(for: .off) == nil)
        #expect(HapticPattern.success.adjusted(for: .reduced) == HapticPattern.success.reduced())
    }

    @Test func reducedKeepsTimingAndHalvesStrength() throws {
        let reduced = HapticPattern.heartbeat.reduced()
        #expect(isClose(reduced.duration, HapticPattern.heartbeat.duration))
        #expect(reduced.name == "Heartbeat")
        let first = try #require(reduced.events.first)
        #expect(isClose(first.peakIntensity, 0.5))
        let rumble = try #require(reduced.events.first { $0.kind == .rumble })
        #expect(rumble.intensity.isConstant)
        #expect(isClose(rumble.peakIntensity, 0.15))     // average of 0.6 → 0, halved
        #expect(reduced.events.allSatisfy { $0.peakIntensity <= 0.5 + 1e-9 })
    }

    @Test func reducedShortensRumbles() {
        let reduced = HapticPattern.error.reduced()
        let rumbles = reduced.events.filter { $0.kind == .rumble }
        #expect(rumbles.count == 1)
        #expect(isClose(rumbles[0].duration, HapticPattern.reducedMaximumRumble))
        #expect(isClose(reduced.duration, HapticPattern.error.duration))
    }

    @Test func reducedThinsOutCloseTaps() {
        // Taps at 0, 0.09 and 0.18 s: the middle one is too close.
        #expect(HapticPattern.error.tapCount == 3)
        #expect(HapticPattern.error.reduced().tapCount == 2)
        // Taps 0.12 s apart: only the first stays.
        #expect(HapticPattern.success.reduced().tapCount == 1)
        #expect(HapticPattern.rattle.reduced().tapCount < HapticPattern.rattle.tapCount)
    }

    @Test func reducedKeepsSystemEquivalents() {
        let reduced = HapticPattern.success.reduced()
        #expect(reduced.systemFeedback == HapticSystemFeedback.success)
        #expect(reduced.watchHaptic == WatchHaptic.success)
    }
}
