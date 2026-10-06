import Testing
@testable import HapticKit

struct WatchCompilationTests {
    @Test func systemEquivalentWins() {
        let sequence = HapticPattern.success.watchHapticSequence()
        #expect(sequence.steps == [WatchHapticSequence.Step(time: 0, haptic: .success)])
        #expect(HapticPattern.error.watchHapticSequence().steps.map(\.haptic) == [.failure])
        #expect(HapticPattern.warning.watchHapticSequence().steps.map(\.haptic) == [.retry])
        #expect(HapticPattern.notification.watchHapticSequence().steps.map(\.haptic) == [.notification])
    }

    @Test func tapsMapByStrength() {
        let sequence = HapticPattern.success.watchHapticSequence(usesSystemHaptic: false)
        #expect(sequence.steps.map(\.haptic) == [.start, .start])
        #expect(isClose(sequence.steps[1].time, 0.12))

        let soft = HapticPattern { Tap(intensity: 0.3) }
        #expect(soft.watchHapticSequence().steps.map(\.haptic) == [.click])
    }

    @Test func heartbeatBeatsSixTimes() {
        let sequence = HapticPattern.heartbeat.watchHapticSequence()
        let times = [0, 0.22, 0.76, 0.98, 1.52, 1.74]
        #expect(sequence.steps.count == times.count)
        for (step, time) in zip(sequence.steps, times) {
            #expect(isClose(step.time, time, tolerance: 1e-6))
            #expect(step.haptic == .start)
        }
        #expect(isClose(sequence.duration, 2.28))
    }

    @Test func closeStepsAreDropped() {
        let sequence = HapticPattern.typing.watchHapticSequence()
        let times = sequence.steps.map(\.time)
        #expect(times.count == 4)
        #expect(zip(times, times.dropFirst()).allSatisfy { $1 - $0 >= HapticPattern.watchMinimumSpacing - 1e-9 })
        #expect(sequence.steps.allSatisfy { $0.haptic == .click })

        let dense = HapticPattern.typing.watchHapticSequence(minimumSpacing: 0)
        #expect(dense.steps.count == 5)
    }

    @Test func rumblesPulseWithTheirEnvelope() {
        let pattern = HapticPattern {
            Rumble(duration: 0.5, intensity: .ramp(from: 1, to: 0))
        }
        let sequence = pattern.watchHapticSequence()
        // Pulses at 0, 0.12, 0.24, 0.36 and 0.48 s with strength 1, 0.76, 0.52, 0.28 and 0.04.
        #expect(sequence.steps.map(\.haptic) == [.start, .start, .start, .click])
        #expect(isClose(sequence.steps[3].time, 0.36, tolerance: 1e-6))
    }

    @Test func emptyPatternsHaveNoSteps() {
        let silent = HapticPattern { Pause(0.5) }
        #expect(silent.watchHapticSequence().steps.isEmpty)
        #expect(isClose(silent.watchHapticSequence().duration, 0.5))
    }

    @Test func systemFeedbackMapsToWatchHaptics() {
        #expect(HapticSystemFeedback.success.watchHaptic == .success)
        #expect(HapticSystemFeedback.error.watchHaptic == .failure)
        #expect(HapticSystemFeedback.increase.watchHaptic == .directionUp)
        #expect(HapticSystemFeedback.selection.watchHaptic == .click)
        #expect(HapticPattern(.decrease).watchHaptic == WatchHaptic.directionDown)
    }
}
