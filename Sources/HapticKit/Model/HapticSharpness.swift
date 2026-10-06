import Foundation

/// How crisp a haptic feels, from a soft, round thump (0) to a precise, mechanical click (1).
///
/// Use one of the presets or any value in `0...1`; literals work too:
///
/// ```swift
/// Tap(.sharp, intensity: 0.8)
/// Tap(0.65)
/// ```
public struct HapticSharpness: Hashable, Sendable, Comparable, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
    /// The sharpness in `0...1`.
    public let value: Double

    /// Creates a sharpness, clamped to `0...1`. NaN becomes `0.5`.
    public init(_ value: Double) {
        self.value = value.isNaN ? 0.5 : min(max(value, 0), 1)
    }

    public init(floatLiteral value: Double) {
        self.init(value)
    }

    public init(integerLiteral value: Int) {
        self.init(Double(value))
    }

    /// 0.1: a round, muffled thump.
    public static let soft = HapticSharpness(0.1)
    /// 0.3: a dull knock.
    public static let dull = HapticSharpness(0.3)
    /// 0.5: neither soft nor sharp.
    public static let medium = HapticSharpness(0.5)
    /// 0.75: a firm, defined tap.
    public static let sharp = HapticSharpness(0.75)
    /// 1.0: the crispest click the hardware can play.
    public static let crisp = HapticSharpness(1)

    /// The presets with their names, softest first.
    public static let presets: [(name: String, sharpness: HapticSharpness)] = [
        ("soft", .soft), ("dull", .dull), ("medium", .medium), ("sharp", .sharp), ("crisp", .crisp),
    ]

    /// The name of the preset with exactly this value, for example `"sharp"`, or `nil`.
    public var presetName: String? {
        Self.presets.first { $0.sharpness == self }?.name
    }

    public static func < (lhs: HapticSharpness, rhs: HapticSharpness) -> Bool {
        lhs.value < rhs.value
    }
}
