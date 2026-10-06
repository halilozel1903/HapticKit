import Foundation
#if os(iOS) && canImport(CoreHaptics)
import CoreHaptics
#endif

/// A pattern compiled for Core Haptics, as plain values: the events and intensity curves that make up a
/// `CHHapticPattern`. Compiling is pure, so it is tested anywhere; on iOS ``makeHapticPattern()`` turns it into
/// the real thing.
public struct CoreHapticsDescription: Hashable, Sendable {
    /// One `CHHapticEvent`.
    public struct Event: Hashable, Sendable {
        public enum EventType: Hashable, Sendable {
            /// `.hapticTransient`
            case transient
            /// `.hapticContinuous`
            case continuous
        }

        public let type: EventType
        /// Seconds from the start of the pattern.
        public let relativeTime: TimeInterval
        /// Seconds; `0` for transient events.
        public let duration: TimeInterval
        /// `.hapticIntensity`, `0...1`.
        public let intensity: Double
        /// `.hapticSharpness`, `0...1`.
        public let sharpness: Double
    }

    /// One control point of a `CHHapticParameterCurve`, relative to the curve's start.
    public struct ControlPoint: Hashable, Sendable {
        public let relativeTime: TimeInterval
        public let value: Double
    }

    /// One `CHHapticParameterCurve` on `.hapticIntensityControl`, which scales everything playing at that time.
    public struct ParameterCurve: Hashable, Sendable {
        /// Seconds from the start of the pattern.
        public let relativeTime: TimeInterval
        /// At most ``CoreHapticsDescription/maximumControlPoints`` points.
        public let controlPoints: [ControlPoint]
    }

    public let events: [Event]
    public let parameterCurves: [ParameterCurve]
    /// The length of the pattern, trailing pauses included.
    public let duration: TimeInterval

    /// Core Haptics accepts at most 16 control points per curve; longer envelopes are split.
    public static let maximumControlPoints = 16
    /// How long after a shaped rumble the intensity control returns to 1, so later haptics play at full strength.
    public static let curveResetDelay: TimeInterval = 0.001
}

extension HapticPattern {
    /// Compiles the pattern for Core Haptics.
    ///
    /// - Taps become transient events.
    /// - A rumble becomes one continuous event at the envelope's peak. When the envelope is not constant, an
    ///   intensity control curve shapes it (values divided by the peak) and then returns to 1.
    ///
    /// Intensity control applies to the whole pattern, so a tap played during a shaped rumble is scaled too.
    public func coreHapticsDescription() -> CoreHapticsDescription {
        var events: [CoreHapticsDescription.Event] = []
        var curves: [CoreHapticsDescription.ParameterCurve] = []
        let allEvents = self.events
        let shapedStarts = allEvents.filter { $0.kind == .rumble && !$0.intensity.isConstant }.map(\.time)

        for event in allEvents {
            switch event.kind {
            case .tap:
                events.append(.init(
                    type: .transient,
                    relativeTime: event.time,
                    duration: 0,
                    intensity: event.peakIntensity,
                    sharpness: event.sharpness.value
                ))
            case .rumble:
                let peak = event.peakIntensity
                events.append(.init(
                    type: .continuous,
                    relativeTime: event.time,
                    duration: event.duration,
                    intensity: peak,
                    sharpness: event.sharpness.value
                ))
                guard !event.intensity.isConstant, peak > 0 else { continue }
                var points = event.intensity.points.map {
                    CoreHapticsDescription.ControlPoint(relativeTime: $0.time * event.duration, value: $0.value / peak)
                }
                // Back to full strength after the rumble, unless the next shaped rumble starts right away.
                let resetTime = event.duration + CoreHapticsDescription.curveResetDelay
                let nextShapedStart = shapedStarts.first { $0 > event.time }
                if nextShapedStart.map({ $0 >= event.time + resetTime }) ?? true {
                    points.append(CoreHapticsDescription.ControlPoint(relativeTime: resetTime, value: 1))
                }
                curves.append(contentsOf: Self.split(points, startingAt: event.time))
            }
        }
        return CoreHapticsDescription(events: events, parameterCurves: curves, duration: duration)
    }

    /// Splits control points into curves of at most 16 points. Each curve after the first starts at the last
    /// point of the previous one, so the envelope stays continuous.
    static func split(
        _ points: [CoreHapticsDescription.ControlPoint],
        startingAt start: TimeInterval
    ) -> [CoreHapticsDescription.ParameterCurve] {
        let size = CoreHapticsDescription.maximumControlPoints
        guard points.count > size else {
            return points.isEmpty ? [] : [CoreHapticsDescription.ParameterCurve(relativeTime: start, controlPoints: points)]
        }
        var curves: [CoreHapticsDescription.ParameterCurve] = []
        var index = 0
        while index < points.count - 1 {
            let chunk = Array(points[index..<min(index + size, points.count)])
            let offset = chunk[0].relativeTime
            let shifted = chunk.map {
                CoreHapticsDescription.ControlPoint(relativeTime: $0.relativeTime - offset, value: $0.value)
            }
            curves.append(CoreHapticsDescription.ParameterCurve(relativeTime: start + offset, controlPoints: shifted))
            index += size - 1
        }
        return curves
    }
}

#if os(iOS) && canImport(CoreHaptics)
extension CoreHapticsDescription {
    /// Builds the `CHHapticPattern`.
    public func makeHapticPattern() throws -> CHHapticPattern {
        let hapticEvents = events.map { event -> CHHapticEvent in
            let parameters = [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(event.intensity)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(event.sharpness)),
            ]
            switch event.type {
            case .transient:
                return CHHapticEvent(eventType: .hapticTransient, parameters: parameters, relativeTime: event.relativeTime)
            case .continuous:
                return CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: parameters,
                    relativeTime: event.relativeTime,
                    duration: event.duration
                )
            }
        }
        let hapticCurves = parameterCurves.map { curve in
            CHHapticParameterCurve(
                parameterID: .hapticIntensityControl,
                controlPoints: curve.controlPoints.map {
                    CHHapticParameterCurve.ControlPoint(relativeTime: $0.relativeTime, value: Float($0.value))
                },
                relativeTime: curve.relativeTime
            )
        }
        return try CHHapticPattern(events: hapticEvents, parameterCurves: hapticCurves)
    }
}

extension HapticPattern {
    /// The pattern as a `CHHapticPattern`, ready for `CHHapticEngine.makePlayer(with:)`.
    public func makeHapticPattern() throws -> CHHapticPattern {
        try coreHapticsDescription().makeHapticPattern()
    }
}
#endif
