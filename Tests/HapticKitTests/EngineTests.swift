import Testing
@testable import HapticKit

@MainActor
struct EngineTests {
    @Test func recordsPlayedPatterns() {
        let engine = RecordingHapticEngine()
        engine.play(.success)
        engine.play(.heartbeat)
        #expect(engine.played == [.success, .heartbeat])
        #expect(engine.lastPlayed == HapticPattern.heartbeat)
    }

    @Test func appliesThePreference() {
        let engine = RecordingHapticEngine()
        engine.play(.levelUp, preference: .reduced)
        engine.play(.levelUp, preference: .off)
        engine.play(.levelUp, preference: .full)
        #expect(engine.played == [HapticPattern.levelUp.reduced(), .levelUp])
    }

    @Test func stopsAndResets() {
        let engine = RecordingHapticEngine(supportsHaptics: false)
        #expect(!engine.supportsHaptics)
        engine.play(.typing)
        engine.stop()
        engine.stop()
        #expect(engine.stopCount == 2)
        engine.reset()
        #expect(engine.played.isEmpty)
        #expect(engine.stopCount == 0)
    }

    @Test func worksThroughTheProtocol() {
        let recorder = RecordingHapticEngine()
        let engine: any HapticEngine = recorder
        engine.play(.rattle, preference: .full)
        engine.stop()
        #expect(recorder.played == [.rattle])
        #expect(recorder.stopCount == 1)
    }

    @Test func liveEngineIsSafeToCall() {
        // On the simulator the hardware has no haptics; playing and stopping must still be harmless.
        let engine = LiveHapticEngine()
        engine.play(.heartbeat)
        engine.stop()
        engine.play(HapticPattern { Pause(0.1) })
    }
}
