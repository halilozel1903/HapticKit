import Foundation

/// One step of a pattern, in the order it was written. Steps play one after another.
public enum HapticStep: Hashable, Sendable {
    /// A short transient tap. It takes ``HapticStep/tapLength`` of the timeline, so taps written back to back
    /// are felt as separate taps.
    case tap(intensity: Double, sharpness: HapticSharpness)
    /// Silence.
    case pause(TimeInterval)
    /// A continuous vibration whose strength follows an envelope.
    case rumble(duration: TimeInterval, intensity: HapticIntensity, sharpness: HapticSharpness)
    /// Steps played `count` times in a row.
    case repeated(count: Int, steps: [HapticStep])

    /// How much of the timeline a tap takes: 40 ms.
    public static let tapLength: TimeInterval = 0.04

    /// How long the step takes on the timeline.
    public var duration: TimeInterval {
        switch self {
        case .tap: HapticStep.tapLength
        case .pause(let duration): HapticStep.sanitized(duration)
        case .rumble(let duration, _, _): HapticStep.sanitized(duration)
        case .repeated(let count, let steps): Double(max(count, 0)) * steps.reduce(0) { $0 + $1.duration }
        }
    }

    /// The step with every repeat written out.
    public var flattened: [HapticStep] {
        switch self {
        case .repeated(let count, let steps):
            let inner = steps.flatMap(\.flattened)
            return Array(repeating: inner, count: max(count, 0)).flatMap { $0 }
        default:
            return [self]
        }
    }

    /// A duration that is finite and not negative.
    static func sanitized(_ duration: TimeInterval) -> TimeInterval {
        duration.isFinite ? max(duration, 0) : 0
    }

    /// An intensity in `0...1`.
    static func unit(_ value: Double) -> Double {
        HapticCurvePoint.unit(value)
    }
}

/// A haptic placed on the timeline of a pattern.
public struct HapticEvent: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// A transient tap.
        case tap
        /// A continuous vibration.
        case rumble
    }

    public let kind: Kind
    /// Seconds from the start of the pattern.
    public let time: TimeInterval
    /// Seconds the event lasts; `0` for taps.
    public let duration: TimeInterval
    /// The strength. Taps are always constant.
    public let intensity: HapticIntensity
    public let sharpness: HapticSharpness

    public init(kind: Kind, time: TimeInterval, duration: TimeInterval, intensity: HapticIntensity, sharpness: HapticSharpness) {
        self.kind = kind
        self.time = time
        self.duration = kind == .tap ? 0 : duration
        self.intensity = intensity
        self.sharpness = sharpness
    }

    /// When the event ends.
    public var endTime: TimeInterval { time + duration }

    /// The strongest moment of the event.
    public var peakIntensity: Double { intensity.peak }
}
