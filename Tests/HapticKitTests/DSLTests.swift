import Testing
@testable import HapticKit

struct DSLTests {
    @Test func buildsStepsInOrder() {
        let pattern = HapticPattern {
            Tap(.sharp, intensity: 0.8)
            Pause(0.08)
            Rumble(duration: 0.3, intensity: .ramp(0.2...1))
        }
        #expect(pattern.steps == [
            .tap(intensity: 0.8, sharpness: .sharp),
            .pause(0.08),
            .rumble(duration: 0.3, intensity: .ramp(from: 0.2, to: 1), sharpness: .soft),
        ])
        #expect(pattern.name == "Custom")
        #expect(isClose(pattern.duration, 0.04 + 0.08 + 0.3))
    }

    @Test func placesEventsOnTheTimeline() {
        let pattern = HapticPattern {
            Tap()
            Tap(intensity: 0.5)
            Pause(0.1)
            Rumble(duration: 0.2, intensity: 0.6, sharpness: .dull)
            Tap(.crisp)
        }
        let events = pattern.events
        #expect(events.map(\.kind) == [.tap, .tap, .rumble, .tap])
        #expect(isClose(events[0].time, 0))
        #expect(isClose(events[1].time, 0.04))
        #expect(isClose(events[2].time, 0.18))
        #expect(isClose(events[2].duration, 0.2))
        #expect(isClose(events[3].time, 0.38))
        #expect(events[3].sharpness == .crisp)
        #expect(pattern.tapCount == 3)
        #expect(pattern.rumbleCount == 1)
    }

    @Test func repeatsAndControlFlow() {
        let strong = true
        let pattern = HapticPattern("Loop") {
            Repeat(3) {
                Tap(.dull)
                Pause(0.2)
            }
            if strong {
                Tap(.crisp)
            } else {
                Tap(.soft)
            }
            for intensity in [0.2, 0.4] {
                Tap(intensity: intensity)
            }
        }
        #expect(pattern.steps.count == 4)
        #expect(pattern.flattenedSteps.count == 6 + 1 + 2)
        #expect(pattern.tapCount == 6)
        #expect(isClose(pattern.duration, 3 * 0.24 + 0.04 * 3))
    }

    @Test func nestsPatterns() {
        let combined = HapticPattern("Combo") {
            HapticPattern.success
            Pause(0.2)
            HapticPattern.countdownTick
        }
        #expect(combined.tapCount == HapticPattern.success.tapCount + HapticPattern.countdownTick.tapCount)
        #expect(isClose(combined.duration, HapticPattern.success.duration + 0.2 + HapticPattern.countdownTick.duration))
    }

    @Test func clampsAndSanitizesInput() {
        let pattern = HapticPattern {
            Tap(2, intensity: 7)
            Pause(-1)
            Pause(.infinity)
            Rumble(duration: .nan, intensity: 1)
            Repeat(-2) { Tap() }
        }
        #expect(pattern.steps.first == HapticStep.tap(intensity: 1, sharpness: .crisp))
        #expect(isClose(pattern.duration, 0.04))
        #expect(pattern.events.count == 1)
    }

    @Test func silentStepsLeaveNoEvents() {
        let pattern = HapticPattern {
            Tap(intensity: 0)
            Rumble(duration: 0.2, intensity: 0)
        }
        #expect(pattern.events.isEmpty)
        #expect(isClose(pattern.duration, 0.24))
        #expect(pattern.summary == "Silent · 0.24 s")
    }

    @Test func summarizesPatterns() {
        #expect(HapticPattern.levelUp.summary == "4 taps · 1 rumble · 0.69 s")
        #expect(HapticPattern.countdownTick.summary == "2 taps · 0.12 s")
    }
}
