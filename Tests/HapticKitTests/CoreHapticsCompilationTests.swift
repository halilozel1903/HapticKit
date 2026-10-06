import Testing
@testable import HapticKit
#if os(iOS) && canImport(CoreHaptics)
import CoreHaptics
#endif

struct CoreHapticsCompilationTests {
    typealias Description = CoreHapticsDescription

    @Test func tapsBecomeTransientEvents() {
        let description = HapticPattern.success.coreHapticsDescription()
        #expect(description.events.count == 2)
        #expect(description.events.allSatisfy { $0.type == .transient && $0.duration == 0 })
        #expect(isClose(description.events[0].relativeTime, 0))
        #expect(isClose(description.events[0].intensity, 0.6))
        #expect(isClose(description.events[0].sharpness, 0.75))
        #expect(isClose(description.events[1].relativeTime, 0.12))
        #expect(isClose(description.events[1].intensity, 1))
        #expect(description.parameterCurves.isEmpty)
        #expect(isClose(description.duration, 0.16))
    }

    @Test func constantRumbleHasNoCurve() {
        let pattern = HapticPattern {
            Rumble(duration: 0.4, intensity: 0.6, sharpness: .medium)
        }
        let description = pattern.coreHapticsDescription()
        #expect(description.events == [
            Description.Event(type: .continuous, relativeTime: 0, duration: 0.4, intensity: 0.6, sharpness: 0.5),
        ])
        #expect(description.parameterCurves.isEmpty)
    }

    @Test func shapedRumbleGetsAnIntensityCurveThatResets() throws {
        let pattern = HapticPattern {
            Tap()
            Rumble(duration: 0.2, intensity: .ramp(from: 0.8, to: 0.2))
        }
        let description = pattern.coreHapticsDescription()
        let rumble = try #require(description.events.last)
        #expect(rumble.type == .continuous)
        #expect(isClose(rumble.relativeTime, 0.04))
        #expect(isClose(rumble.intensity, 0.8))

        let curve = try #require(description.parameterCurves.first)
        #expect(description.parameterCurves.count == 1)
        #expect(isClose(curve.relativeTime, 0.04))
        let points = curve.controlPoints
        #expect(points.count == 3)
        #expect(isClose(points[0].relativeTime, 0))
        #expect(isClose(points[0].value, 1))
        #expect(isClose(points[1].relativeTime, 0.2))
        #expect(isClose(points[1].value, 0.25))
        #expect(isClose(points[2].relativeTime, 0.2 + Description.curveResetDelay))
        #expect(isClose(points[2].value, 1))
    }

    @Test func backToBackShapedRumblesSkipTheReset() {
        let pattern = HapticPattern {
            Rumble(duration: 0.2, intensity: .ramp(0...1))
            Rumble(duration: 0.2, intensity: .ramp(from: 1, to: 0))
        }
        let curves = pattern.coreHapticsDescription().parameterCurves
        #expect(curves.count == 2)
        #expect(curves[0].controlPoints.count == 2)
        #expect(curves[1].controlPoints.count == 3)
        #expect(isClose(curves[1].relativeTime, 0.2))
    }

    @Test func longEnvelopesAreSplitIntoCurvesOfSixteenPoints() {
        let values = (0..<20).map { $0.isMultiple(of: 2) ? 1.0 : 0.5 }
        let pattern = HapticPattern {
            Rumble(duration: 1.9, intensity: .curve(values))
        }
        let curves = pattern.coreHapticsDescription().parameterCurves
        #expect(curves.count == 2)
        #expect(curves.allSatisfy { $0.controlPoints.count <= Description.maximumControlPoints })
        #expect(curves[0].controlPoints.count == 16)
        #expect(curves[1].controlPoints.count == 6)          // 20 points + reset, one shared
        #expect(isClose(curves[1].relativeTime, 1.5))        // point 15 of 20 over 1.9 s
        #expect(isClose(curves[1].controlPoints[0].relativeTime, 0))
        #expect(isClose(curves[1].controlPoints[0].value, 0.5))
    }

    @Test func heartbeatCompiles() {
        let description = HapticPattern.heartbeat.coreHapticsDescription()
        #expect(description.events.filter { $0.type == .transient }.count == 6)
        #expect(description.events.filter { $0.type == .continuous }.count == 3)
        #expect(description.parameterCurves.count == 3)
        #expect(isClose(description.duration, 2.28))
    }

    @Test(arguments: HapticPattern.builtIns)
    func builtInsCompile(pattern: HapticPattern) throws {
        let description = pattern.coreHapticsDescription()
        #expect(!description.events.isEmpty)
        #expect(description.events.allSatisfy { (0...1).contains($0.intensity) && (0...1).contains($0.sharpness) })
        #expect(description.parameterCurves.allSatisfy { $0.controlPoints.count <= Description.maximumControlPoints })
        #if os(iOS) && canImport(CoreHaptics)
        _ = try pattern.makeHapticPattern()
        #endif
    }
}
