#if canImport(SwiftUI)
import SwiftUI

/// Draws a pattern so it can be seen: taps as bars as tall as they are strong, rumbles as filled envelopes, colored
/// by sharpness from soft (pink) to crisp (cyan), with a time grid and an optional playhead.
///
/// ```swift
/// HapticTimelineView(pattern: .heartbeat)
///     .frame(height: 120)
///
/// HapticTimelineView(pattern: .levelUp, progress: 0.4, showsTimeLabels: false)   // with a playhead
/// ```
public struct HapticTimelineView: View {
    let pattern: HapticPattern
    let progress: Double?
    let span: TimeInterval?
    let showsGrid: Bool
    let showsTimeLabels: Bool

    /// - Parameters:
    ///   - pattern: The pattern to draw.
    ///   - progress: Where the playhead is, from 0 to 1 of the pattern's duration; `nil` hides it.
    ///   - span: Seconds across the width; defaults to the pattern's duration.
    ///   - showsGrid: Draws vertical lines at round times.
    ///   - showsTimeLabels: Labels the grid lines with seconds below the drawing.
    public init(
        pattern: HapticPattern,
        progress: Double? = nil,
        span: TimeInterval? = nil,
        showsGrid: Bool = true,
        showsTimeLabels: Bool = true
    ) {
        self.pattern = pattern
        self.progress = progress
        self.span = span
        self.showsGrid = showsGrid
        self.showsTimeLabels = showsTimeLabels
    }

    /// The color for a sharpness: pink for soft, violet for medium, cyan for crisp.
    public static func color(for sharpness: HapticSharpness) -> Color {
        Color(hue: 0.92 - 0.37 * sharpness.value, saturation: 0.75, brightness: 1)
    }

    public var body: some View {
        Canvas { context, size in
            HapticTimelineView.draw(
                pattern: pattern,
                progress: progress,
                span: span,
                showsGrid: showsGrid,
                showsTimeLabels: showsTimeLabels,
                in: &context,
                size: size
            )
        }
        .accessibilityElement()
        .accessibilityLabel(Text("\(pattern.name) haptic timeline"))
        .accessibilityValue(Text(pattern.summary))
    }

    private static func draw(
        pattern: HapticPattern,
        progress: Double?,
        span: TimeInterval?,
        showsGrid: Bool,
        showsTimeLabels: Bool,
        in context: inout GraphicsContext,
        size: CGSize
    ) {
        let labelSpace: CGFloat = showsTimeLabels ? 14 : 0
        let topInset: CGFloat = 4
        let plot = CGSize(width: size.width, height: max(size.height - labelSpace - topInset, 1))
        let layout = HapticTimelineLayout(pattern: pattern, size: plot, span: span)
        let gridTimes = layout.gridTimes(maximumCount: size.width > 240 ? 6 : 4)

        // Everything above the labels, shifted down a little so the strongest bars are not clipped.
        var plotContext = context
        plotContext.translateBy(x: 0, y: topInset)

        if showsGrid {
            for time in gridTimes {
                let x = min(max(layout.x(at: time), 0.5), plot.width - 0.5)
                var line = Path()
                line.move(to: CGPoint(x: x, y: 0))
                line.addLine(to: CGPoint(x: x, y: plot.height))
                plotContext.stroke(line, with: .color(.secondary.opacity(0.25)), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
            }
        }
        var baseline = Path()
        baseline.move(to: CGPoint(x: 0, y: plot.height))
        baseline.addLine(to: CGPoint(x: plot.width, y: plot.height))
        plotContext.stroke(baseline, with: .color(.secondary.opacity(0.5)), lineWidth: 1)

        let events = pattern.events
        // Rumbles first, so taps on top of them stay visible.
        for event in events where event.kind == .rumble {
            let points = layout.envelope(for: event)
            guard let first = points.first, let last = points.last else { continue }
            let tint = color(for: event.sharpness)
            var area = Path()
            area.move(to: CGPoint(x: first.x, y: plot.height))
            for point in points { area.addLine(to: point) }
            area.addLine(to: CGPoint(x: last.x, y: plot.height))
            area.closeSubpath()
            plotContext.fill(
                area,
                with: .linearGradient(
                    Gradient(colors: [tint.opacity(0.75), tint.opacity(0.15)]),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: 0, y: plot.height)
                )
            )
            var edge = Path()
            edge.addLines(points)
            plotContext.stroke(edge, with: .color(tint), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        for event in events where event.kind == .tap {
            let rect = layout.bar(for: event)
            let tint = color(for: event.sharpness)
            let bar = Path(roundedRect: rect, cornerRadius: rect.width / 2)
            plotContext.fill(
                bar,
                with: .linearGradient(
                    Gradient(colors: [tint, tint.opacity(0.55)]),
                    startPoint: CGPoint(x: rect.midX, y: rect.minY),
                    endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                )
            )
            let cap = CGRect(x: rect.midX - rect.width * 0.6, y: rect.minY - rect.width * 0.6, width: rect.width * 1.2, height: rect.width * 1.2)
            plotContext.fill(Path(ellipseIn: cap), with: .color(tint))
        }

        if let progress, progress.isFinite {
            let x = layout.x(at: min(max(progress, 0), 1) * pattern.duration)
            var line = Path()
            line.move(to: CGPoint(x: x, y: -topInset))
            line.addLine(to: CGPoint(x: x, y: plot.height))
            plotContext.stroke(line, with: .color(.primary), lineWidth: 2)
            plotContext.fill(Path(ellipseIn: CGRect(x: x - 4, y: plot.height - 4, width: 8, height: 8)), with: .color(.primary))
        }

        if showsTimeLabels {
            for (index, time) in gridTimes.enumerated() {
                let x = layout.x(at: time)
                let anchor: UnitPoint = index == 0 ? .topLeading : (x >= plot.width - 1 ? .topTrailing : .top)
                let label = Text(HapticCodeFormatter.number(time) + (index == 0 ? "" : " s"))
                    .font(.system(size: 9, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
                context.draw(label, at: CGPoint(x: x, y: topInset + plot.height + 2), anchor: anchor)
            }
        }
    }
}
#endif
