import Foundation

/// Anything that can be written inside a ``HapticPattern`` builder: ``Tap``, ``Pause``, ``Rumble``, ``Repeat``
/// or another ``HapticPattern``.
public protocol HapticPatternElement: Sendable {
    /// The steps the element adds to the pattern.
    var hapticSteps: [HapticStep] { get }
}

/// The result builder behind `HapticPattern { … }` and `Repeat(n) { … }`. Supports `if`, `if`/`else`,
/// `switch`, `for` loops and `if #available`.
@resultBuilder
public enum HapticPatternBuilder {
    public static func buildExpression(_ element: some HapticPatternElement) -> [HapticStep] {
        element.hapticSteps
    }

    public static func buildExpression(_ steps: [HapticStep]) -> [HapticStep] {
        steps
    }

    public static func buildBlock(_ components: [HapticStep]...) -> [HapticStep] {
        components.flatMap { $0 }
    }

    public static func buildOptional(_ component: [HapticStep]?) -> [HapticStep] {
        component ?? []
    }

    public static func buildEither(first component: [HapticStep]) -> [HapticStep] {
        component
    }

    public static func buildEither(second component: [HapticStep]) -> [HapticStep] {
        component
    }

    public static func buildArray(_ components: [[HapticStep]]) -> [HapticStep] {
        components.flatMap { $0 }
    }

    public static func buildLimitedAvailability(_ component: [HapticStep]) -> [HapticStep] {
        component
    }
}

/// A short transient tap, like a finger flick on the glass.
///
/// ```swift
/// Tap()                          // medium sharpness, full strength
/// Tap(.sharp, intensity: 0.8)
/// ```
///
/// A tap takes 40 ms of the timeline (``HapticStep/tapLength``).
public struct Tap: HapticPatternElement, Hashable {
    public let sharpness: HapticSharpness
    public let intensity: Double

    /// - Parameters:
    ///   - sharpness: From `.soft` to `.crisp`, or any value in `0...1`.
    ///   - intensity: Strength in `0...1`.
    public init(_ sharpness: HapticSharpness = .medium, intensity: Double = 1) {
        self.sharpness = sharpness
        self.intensity = HapticStep.unit(intensity)
    }

    public var hapticSteps: [HapticStep] {
        [.tap(intensity: intensity, sharpness: sharpness)]
    }
}

/// Silence for a number of seconds: `Pause(0.08)`.
public struct Pause: HapticPatternElement, Hashable {
    public let duration: TimeInterval

    public init(_ duration: TimeInterval) {
        self.duration = HapticStep.sanitized(duration)
    }

    public var hapticSteps: [HapticStep] {
        [.pause(duration)]
    }
}

/// A continuous vibration that follows an intensity envelope.
///
/// ```swift
/// Rumble(duration: 0.3)                                     // constant, full strength
/// Rumble(duration: 0.3, intensity: .ramp(0.2...1))          // swells
/// Rumble(duration: 0.5, intensity: .ramp(from: 1, to: 0), sharpness: .dull)
/// ```
public struct Rumble: HapticPatternElement, Hashable {
    public let duration: TimeInterval
    public let intensity: HapticIntensity
    public let sharpness: HapticSharpness

    public init(duration: TimeInterval, intensity: HapticIntensity = 1, sharpness: HapticSharpness = .soft) {
        self.duration = HapticStep.sanitized(duration)
        self.intensity = intensity
        self.sharpness = sharpness
    }

    public var hapticSteps: [HapticStep] {
        [.rumble(duration: duration, intensity: intensity, sharpness: sharpness)]
    }
}

/// Plays its steps several times in a row.
///
/// ```swift
/// Repeat(3) {
///     Tap(.dull)
///     Pause(0.5)
/// }
/// ```
public struct Repeat: HapticPatternElement, Hashable {
    public let count: Int
    public let steps: [HapticStep]

    public init(_ count: Int, @HapticPatternBuilder _ content: () -> [HapticStep]) {
        self.count = max(count, 0)
        self.steps = content()
    }

    public var hapticSteps: [HapticStep] {
        [.repeated(count: count, steps: steps)]
    }
}
