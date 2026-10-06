import Foundation

/// Writes a pattern back as HapticKit DSL source, for code previews and for sharing patterns built in an editor.
///
/// ```swift
/// HapticPattern.success.swiftCode
/// // HapticPattern("Success") {
/// //     Tap(.sharp, intensity: 0.6)
/// //     Pause(0.08)
/// //     Tap(.crisp)
/// // }
/// ```
public enum HapticCodeFormatter {
    /// The indentation of one level.
    public static let indent = "    "

    /// The whole pattern as `HapticPattern("Name") { … }`.
    public static func code(for pattern: HapticPattern) -> String {
        var lines = ["HapticPattern(\(stringLiteral(pattern.name))) {"]
        lines += pattern.steps.flatMap { code(for: $0, depth: 1) }
        lines.append("}")
        return lines.joined(separator: "\n")
    }

    /// One step as lines of code at a nesting depth.
    public static func code(for step: HapticStep, depth: Int = 0) -> [String] {
        let prefix = String(repeating: indent, count: max(depth, 0))
        switch step {
        case .tap(let intensity, let sharpness):
            var arguments: [String] = []
            if sharpness != .medium { arguments.append(code(for: sharpness)) }
            if abs(intensity - 1) > 1e-9 { arguments.append("intensity: \(number(intensity))") }
            return [prefix + "Tap(\(arguments.joined(separator: ", ")))"]
        case .pause(let duration):
            return [prefix + "Pause(\(number(duration)))"]
        case .rumble(let duration, let intensity, let sharpness):
            var arguments = ["duration: \(number(duration))"]
            if intensity != HapticIntensity.constant(1) { arguments.append("intensity: \(code(for: intensity))") }
            if sharpness != .soft { arguments.append("sharpness: \(code(for: sharpness))") }
            return [prefix + "Rumble(\(arguments.joined(separator: ", ")))"]
        case .repeated(let count, let steps):
            var lines = [prefix + "Repeat(\(count)) {"]
            lines += steps.flatMap { code(for: $0, depth: depth + 1) }
            lines.append(prefix + "}")
            return lines
        }
    }

    /// `.sharp` for a preset, otherwise the number.
    public static func code(for sharpness: HapticSharpness) -> String {
        if let name = sharpness.presetName { return "." + name }
        return number(sharpness.value)
    }

    /// `0.7`, `.ramp(0.2...1)`, `.ramp(from: 1, to: 0)`, `.curve([…])` or `.curve(points: […])`.
    public static func code(for intensity: HapticIntensity) -> String {
        let points = intensity.points
        if intensity.isConstant {
            return number(points.first?.value ?? 0)
        }
        if points.count == 2 {
            let start = points[0].value
            let end = points[1].value
            return start < end ? ".ramp(\(number(start))...\(number(end)))" : ".ramp(from: \(number(start)), to: \(number(end)))"
        }
        let last = Double(points.count - 1)
        let evenlySpaced = points.enumerated().allSatisfy { index, point in
            abs(point.time - Double(index) / last) < 1e-6
        }
        if evenlySpaced {
            return ".curve([\(points.map { number($0.value) }.joined(separator: ", "))])"
        }
        let list = points.map { "HapticCurvePoint(time: \(number($0.time)), value: \(number($0.value)))" }
        return ".curve(points: [\(list.joined(separator: ", "))])"
    }

    /// A number with up to three decimals and no trailing zeros, independent of the locale: `0.08`, `1`, `0.333`.
    public static func number(_ value: Double) -> String {
        guard value.isFinite else { return "0" }
        let rounded = (value * 1000).rounded() / 1000
        if rounded == rounded.rounded(), abs(rounded) < 1e12 {
            return String(Int(rounded))
        }
        var text = String(format: "%.3f", rounded)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    /// A Swift string literal with quotes and backslashes escaped.
    static func stringLiteral(_ text: String) -> String {
        let escaped = text
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        return "\"\(escaped)\""
    }
}

extension HapticPattern {
    /// The pattern as HapticKit DSL source. See ``HapticCodeFormatter``.
    public var swiftCode: String {
        HapticCodeFormatter.code(for: self)
    }
}
