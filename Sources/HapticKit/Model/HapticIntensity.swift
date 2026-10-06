import Foundation

/// A point of an intensity envelope: `time` is the fraction of the rumble (`0...1`), `value` the strength (`0...1`).
public struct HapticCurvePoint: Hashable, Sendable {
    public let time: Double
    public let value: Double

    /// Creates a point, clamping both coordinates to `0...1`. NaN becomes `0`.
    public init(time: Double, value: Double) {
        self.time = HapticCurvePoint.unit(time)
        self.value = HapticCurvePoint.unit(value)
    }

    static func unit(_ number: Double) -> Double {
        number.isNaN ? 0 : min(max(number, 0), 1)
    }
}

/// How strong a rumble is over its duration: constant, a ramp or any curve.
///
/// A number literal is a constant intensity:
///
/// ```swift
/// Rumble(duration: 0.3, intensity: 0.7)
/// Rumble(duration: 0.3, intensity: .ramp(0.2...1))          // swells from 0.2 to 1
/// Rumble(duration: 0.3, intensity: .ramp(from: 1, to: 0))   // fades out
/// Rumble(duration: 0.4, intensity: .curve([0.2, 1, 0.4, 0.8]))
/// ```
public struct HapticIntensity: Hashable, Sendable, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
    /// The envelope, sorted by time, starting at time 0 and ending at time 1. Always at least two points.
    public let points: [HapticCurvePoint]

    /// Creates an envelope from points. Points are sorted by time; the first and last values are extended to
    /// times 0 and 1 when needed. An empty list is silence.
    public init(points: [HapticCurvePoint]) {
        var sorted = points.sorted { $0.time < $1.time }
        if sorted.isEmpty {
            sorted = [HapticCurvePoint(time: 0, value: 0), HapticCurvePoint(time: 1, value: 0)]
        }
        if let first = sorted.first, first.time > 0 {
            sorted.insert(HapticCurvePoint(time: 0, value: first.value), at: 0)
        }
        if let last = sorted.last, last.time < 1 {
            sorted.append(HapticCurvePoint(time: 1, value: last.value))
        }
        self.points = sorted
    }

    public init(floatLiteral value: Double) {
        self = .constant(value)
    }

    public init(integerLiteral value: Int) {
        self = .constant(Double(value))
    }

    /// The same strength for the whole rumble.
    public static func constant(_ value: Double) -> HapticIntensity {
        HapticIntensity(points: [HapticCurvePoint(time: 0, value: value), HapticCurvePoint(time: 1, value: value)])
    }

    /// A linear swell from the lower to the upper bound: `.ramp(0.2...1)`.
    public static func ramp(_ range: ClosedRange<Double>) -> HapticIntensity {
        ramp(from: range.lowerBound, to: range.upperBound)
    }

    /// A linear change from one strength to another, up or down: `.ramp(from: 1, to: 0)` fades out.
    public static func ramp(from start: Double, to end: Double) -> HapticIntensity {
        HapticIntensity(points: [HapticCurvePoint(time: 0, value: start), HapticCurvePoint(time: 1, value: end)])
    }

    /// Values spread evenly over the rumble: `.curve([0.2, 1, 0.4])` peaks in the middle. One value is constant.
    public static func curve(_ values: [Double]) -> HapticIntensity {
        guard values.count > 1 else { return .constant(values.first ?? 0) }
        let last = Double(values.count - 1)
        return HapticIntensity(points: values.enumerated().map { index, value in
            HapticCurvePoint(time: Double(index) / last, value: value)
        })
    }

    /// An envelope with points at any time.
    public static func curve(points: [HapticCurvePoint]) -> HapticIntensity {
        HapticIntensity(points: points)
    }

    /// `true` when every point has the same value.
    public var isConstant: Bool {
        guard let first = points.first?.value else { return true }
        return points.allSatisfy { abs($0.value - first) < 1e-9 }
    }

    /// The strongest value of the envelope.
    public var peak: Double {
        points.map(\.value).max() ?? 0
    }

    /// The time-weighted average of the envelope (its area).
    public var average: Double {
        var area = 0.0
        for (start, end) in zip(points, points.dropFirst()) {
            area += (end.time - start.time) * (start.value + end.value) / 2
        }
        return area
    }

    /// The strength at a fraction of the rumble, linearly interpolated between the points.
    public func value(at fraction: Double) -> Double {
        let time = HapticCurvePoint.unit(fraction)
        guard let first = points.first else { return 0 }
        if time <= first.time { return first.value }
        for (start, end) in zip(points, points.dropFirst()) where time <= end.time {
            let span = end.time - start.time
            guard span > 0 else { return end.value }
            return start.value + (end.value - start.value) * (time - start.time) / span
        }
        return points.last?.value ?? 0
    }

    /// The envelope with every value multiplied by `factor` (clamped to `0...1`).
    public func scaled(by factor: Double) -> HapticIntensity {
        HapticIntensity(points: points.map { HapticCurvePoint(time: $0.time, value: $0.value * factor) })
    }
}
