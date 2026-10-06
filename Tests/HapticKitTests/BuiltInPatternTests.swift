import Testing
@testable import HapticKit

struct BuiltInPatternTests {
    @Test func namesAreUnique() {
        let names = HapticPattern.builtIns.map(\.name)
        #expect(Set(names).count == names.count)
        #expect(names.count == 9)
    }

    @Test(arguments: HapticPattern.builtIns)
    func playableAndShort(pattern: HapticPattern) {
        #expect(!pattern.events.isEmpty)
        #expect(pattern.duration > 0)
        #expect(pattern.duration < 3)
        #expect(pattern.id == pattern.name)
    }

    @Test func systemFeedbackRoundTrips() {
        #expect(HapticPattern(.success) == .success)
        #expect(HapticPattern(.error) == .error)
        for feedback in HapticSystemFeedback.allCases {
            let pattern = HapticPattern(feedback)
            #expect(pattern.systemFeedback == feedback)
            #expect(!pattern.events.isEmpty)
        }
    }

    @Test func heartbeatHasNoSystemEquivalent() {
        #expect(HapticPattern.heartbeat.systemFeedback == nil)
        #expect(HapticPattern.heartbeat.watchHaptic == nil)
    }
}
