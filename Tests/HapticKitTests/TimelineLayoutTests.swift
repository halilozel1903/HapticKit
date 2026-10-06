import CoreGraphics
import Testing
@testable import HapticKit

struct TimelineLayoutTests {
    let size = CGSize(width: 200, height: 100)

    @Test func placesTapBars() throws {
        let pattern = HapticPattern {
            Pause(0.5)
            Tap(intensity: 0.5)
        }
        let layout = HapticTimelineLayout(pattern: pattern, size: size, span: 1)
        let event = try #require(pattern.events.first)
        let bar = layout.bar(for: event)
        #expect(layout.barWidth == 3)
        #expect(bar == CGRect(x: 98.5, y: 50, width: 3, height: 50))
    }

    @Test func keepsBarsInside() throws {
        let pattern = HapticPattern { Tap() }
        let layout = HapticTimelineLayout(pattern: pattern, size: size)
        let bar = layout.bar(for: try #require(pattern.events.first))
        #expect(bar.minX >= 0)
        #expect(bar.minY == 0)
    }

    @Test func tracesEnvelopes() throws {
        let pattern = HapticPattern {
            Rumble(duration: 0.5, intensity: .ramp(0...1))
        }
        let layout = HapticTimelineLayout(pattern: pattern, size: size, span: 1)
        let points = layout.envelope(for: try #require(pattern.events.first))
        #expect(points == [CGPoint(x: 0, y: 100), CGPoint(x: 100, y: 0)])
    }

    @Test func picksRoundGridTimes() {
        let layout = HapticTimelineLayout(pattern: .success, size: size, span: 1)
        #expect(layout.gridTimes(maximumCount: 6) == [0, 0.25, 0.5, 0.75, 1])
        let heartbeat = HapticTimelineLayout(pattern: .heartbeat, size: size)
        #expect(heartbeat.gridTimes(maximumCount: 6) == [0, 0.5, 1, 1.5, 2])
    }

    @Test func clampsTimeAndSpan() {
        let empty = HapticTimelineLayout(pattern: HapticPattern { }, size: size)
        #expect(empty.span == 0.1)
        #expect(empty.x(at: 5) == 200)
        #expect(empty.x(at: -1) == 0)
        #expect(empty.y(forIntensity: 2) == 0)
    }
}
