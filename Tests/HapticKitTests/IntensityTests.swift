import Testing
@testable import HapticKit

struct IntensityTests {
    @Test func literalsAreConstant() {
        let intensity: HapticIntensity = 0.7
        #expect(intensity.isConstant)
        #expect(isClose(intensity.peak, 0.7))
        #expect(isClose(intensity.value(at: 0.42), 0.7))
        let one: HapticIntensity = 1
        #expect(one == .constant(1))
    }

    @Test func rampsInterpolate() {
        let up = HapticIntensity.ramp(0.2...1)
        #expect(!up.isConstant)
        #expect(isClose(up.value(at: 0), 0.2))
        #expect(isClose(up.value(at: 0.5), 0.6))
        #expect(isClose(up.value(at: 1), 1))
        #expect(isClose(up.average, 0.6))

        let down = HapticIntensity.ramp(from: 1, to: 0)
        #expect(isClose(down.value(at: 0.25), 0.75))
        #expect(isClose(down.value(at: 2), 0))
        #expect(isClose(down.value(at: -1), 1))
    }

    @Test func curvesSpreadEvenly() {
        let curve = HapticIntensity.curve([0, 1, 0])
        #expect(curve.points.map(\.time) == [0, 0.5, 1])
        #expect(isClose(curve.value(at: 0.25), 0.5))
        #expect(isClose(curve.peak, 1))
        #expect(isClose(curve.average, 0.5))
        #expect(HapticIntensity.curve([0.4]) == .constant(0.4))
    }

    @Test func pointsAreSortedClampedAndExtended() {
        let curve = HapticIntensity.curve(points: [
            HapticCurvePoint(time: 0.8, value: 2),
            HapticCurvePoint(time: 0.2, value: -1),
        ])
        #expect(curve.points == [
            HapticCurvePoint(time: 0, value: 0),
            HapticCurvePoint(time: 0.2, value: 0),
            HapticCurvePoint(time: 0.8, value: 1),
            HapticCurvePoint(time: 1, value: 1),
        ])
        #expect(HapticIntensity(points: []).peak == 0)
    }

    @Test func scaling() {
        let scaled = HapticIntensity.ramp(0.4...1).scaled(by: 0.5)
        #expect(isClose(scaled.value(at: 0), 0.2))
        #expect(isClose(scaled.value(at: 1), 0.5))
    }

    @Test func sharpnessPresets() {
        #expect(HapticSharpness.sharp.presetName == "sharp")
        #expect(HapticSharpness(0.42).presetName == nil)
        #expect(HapticSharpness(3).value == 1)
        #expect(HapticSharpness(.nan).value == 0.5)
        let literal: HapticSharpness = 0.3
        #expect(literal == .dull)
        #expect(HapticSharpness.soft < .crisp)
    }
}
