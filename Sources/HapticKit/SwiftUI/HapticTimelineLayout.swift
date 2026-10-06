import CoreGraphics
import Foundation

/// The geometry of a timeline drawing: where each tap bar and rumble envelope goes in a rectangle. Plain math,
/// used by ``HapticTimelineView`` and available for drawings of your own.
///
/// Time runs left to right; strength runs bottom (0) to top (1).
public struct HapticTimelineLayout: Equatable, Sendable {
    /// The drawing area.
    public let size: CGSize
    /// The time span drawn across the width, at least 0.1 s.
    public let span: TimeInterval

    /// - Parameters:
    ///   - size: The drawing area.
    ///   - span: Seconds across the width. Defaults to the pattern's duration; pass the same span to several
    ///     timelines to compare them on one scale.
    public init(pattern: HapticPattern, size: CGSize, span: TimeInterval? = nil) {
        self.size = size
        let requested = span ?? pattern.duration
        self.span = requested.isFinite ? max(requested, 0.1) : 0.1
    }

    /// The width of a tap bar: about 1.2 % of the width, between 3 and 8 points.
    public var barWidth: CGFloat {
        min(max(size.width * 0.012, 3), 8)
    }

    /// The x coordinate of a time, clamped to the drawing area.
    public func x(at time: TimeInterval) -> CGFloat {
        let fraction = min(max(time / span, 0), 1)
        return size.width * CGFloat(fraction)
    }

    /// The y coordinate of a strength.
    public func y(forIntensity intensity: Double) -> CGFloat {
        let value = min(max(intensity.isNaN ? 0 : intensity, 0), 1)
        return size.height * CGFloat(1 - value)
    }

    /// The bar of a tap: centered on its time (kept inside the area), rising from the bottom to its strength.
    public func bar(for event: HapticEvent) -> CGRect {
        let width = barWidth
        let height = max(size.height - y(forIntensity: event.peakIntensity), 2)
        let center = min(max(x(at: event.time), width / 2), max(size.width - width / 2, width / 2))
        return CGRect(x: center - width / 2, y: size.height - height, width: width, height: height)
    }

    /// The top edge of a rumble's envelope, left to right.
    public func envelope(for event: HapticEvent) -> [CGPoint] {
        event.intensity.points.map { point in
            CGPoint(x: x(at: event.time + point.time * event.duration), y: y(forIntensity: point.value))
        }
    }

    /// Times for grid lines and labels: multiples of a round step (0.05, 0.1, 0.25, 0.5, 1, 2 or 5 seconds), at
    /// most `maximumCount` of them, starting at 0.
    public func gridTimes(maximumCount: Int = 6) -> [TimeInterval] {
        let count = max(maximumCount, 2)
        let steps: [TimeInterval] = [0.05, 0.1, 0.25, 0.5, 1, 2, 5, 10, 30, 60]
        let step = steps.first { span / $0 <= Double(count - 1) + 1e-9 } ?? span
        var times: [TimeInterval] = []
        var index = 0
        while Double(index) * step <= span + 1e-9 {
            times.append(Double(index) * step)
            index += 1
        }
        return times
    }
}
