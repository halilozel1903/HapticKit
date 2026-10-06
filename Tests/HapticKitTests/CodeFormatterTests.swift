import Testing
@testable import HapticKit

struct CodeFormatterTests {
    @Test func formatsNumbersWithoutLocale() {
        #expect(HapticCodeFormatter.number(0.08) == "0.08")
        #expect(HapticCodeFormatter.number(1) == "1")
        #expect(HapticCodeFormatter.number(1.0 / 3) == "0.333")
        #expect(HapticCodeFormatter.number(0.1 + 0.2) == "0.3")
        #expect(HapticCodeFormatter.number(-0.5) == "-0.5")
        #expect(HapticCodeFormatter.number(.nan) == "0")
    }

    @Test func formatsSuccess() {
        #expect(HapticPattern.success.swiftCode == """
        HapticPattern("Success") {
            Tap(.sharp, intensity: 0.6)
            Pause(0.08)
            Tap(.crisp)
        }
        """)
    }

    @Test func formatsRepeatsAndRumbles() {
        #expect(HapticPattern.heartbeat.swiftCode == """
        HapticPattern("Heartbeat") {
            Repeat(3) {
                Tap(.dull)
                Rumble(duration: 0.12, intensity: .ramp(from: 0.6, to: 0))
                Pause(0.06)
                Tap(.dull, intensity: 0.65)
                Pause(0.5)
            }
        }
        """)
    }

    @Test func formatsIntensities() {
        #expect(HapticCodeFormatter.code(for: HapticIntensity.constant(0.7)) == "0.7")
        #expect(HapticCodeFormatter.code(for: HapticIntensity.ramp(0.2...1)) == ".ramp(0.2...1)")
        #expect(HapticCodeFormatter.code(for: HapticIntensity.ramp(from: 1, to: 0)) == ".ramp(from: 1, to: 0)")
        #expect(HapticCodeFormatter.code(for: HapticIntensity.curve([0.2, 1, 0.4])) == ".curve([0.2, 1, 0.4])")
        let uneven = HapticIntensity.curve(points: [
            HapticCurvePoint(time: 0, value: 0),
            HapticCurvePoint(time: 0.2, value: 1),
            HapticCurvePoint(time: 1, value: 0),
        ])
        #expect(HapticCodeFormatter.code(for: uneven)
            == ".curve(points: [HapticCurvePoint(time: 0, value: 0), HapticCurvePoint(time: 0.2, value: 1), HapticCurvePoint(time: 1, value: 0)])")
    }

    @Test func formatsDefaultsAndCustomSharpness() {
        let pattern = HapticPattern("Mixed \"one\"") {
            Tap()
            Tap(0.65, intensity: 0.5)
            Rumble(duration: 0.3)
            Rumble(duration: 0.2, intensity: 0.4, sharpness: .crisp)
        }
        #expect(pattern.swiftCode == """
        HapticPattern("Mixed \\"one\\"") {
            Tap()
            Tap(0.65, intensity: 0.5)
            Rumble(duration: 0.3)
            Rumble(duration: 0.2, intensity: 0.4, sharpness: .crisp)
        }
        """)
    }

    @Test(arguments: HapticPattern.builtIns)
    func builtInsMentionTheirName(pattern: HapticPattern) {
        #expect(pattern.swiftCode.hasPrefix("HapticPattern(\"\(pattern.name)\") {"))
        #expect(pattern.swiftCode.hasSuffix("}"))
    }
}
