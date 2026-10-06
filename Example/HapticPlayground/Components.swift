import HapticKit
import SwiftUI
import UIKit

/// A rounded card with a title.
struct Card<Content: View>: View {
    let title: String
    var systemImage: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
            .font(.footnote.weight(.semibold))
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// The timeline of a pattern with its playhead, a legend and a play button.
struct TimelineCard: View {
    let model: PlaygroundModel
    let pattern: HapticPattern
    var height: CGFloat = 150

    var body: some View {
        Card(title: "Timeline", systemImage: "waveform") {
            TimelineView(.animation(paused: !model.isPlaying)) { context in
                HapticTimelineView(pattern: pattern, progress: model.progress(of: pattern, at: context.date))
            }
            .frame(height: height)

            HStack(spacing: 14) {
                LegendItem(title: "Tap") {
                    Capsule().fill(HapticTimelineView.color(for: .sharp)).frame(width: 4, height: 14)
                }
                LegendItem(title: "Rumble") {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(HapticTimelineView.color(for: .soft).opacity(0.6))
                        .frame(width: 16, height: 10)
                }
                Spacer(minLength: 0)
                HStack(spacing: 4) {
                    Text("soft")
                    LinearGradient(
                        colors: stride(from: 0.0, through: 1.0, by: 0.25).map { HapticTimelineView.color(for: HapticSharpness($0)) },
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 54, height: 6)
                    .clipShape(Capsule())
                    Text("crisp")
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Color shows sharpness, from soft in pink to crisp in cyan")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)

            Button {
                if model.isPlaying {
                    model.stop()
                } else {
                    model.play(pattern)
                }
            } label: {
                Label(model.isPlaying ? "Stop" : "Play", systemImage: model.isPlaying ? "stop.fill" : "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(PatternStyle.of(pattern).tint)
        }
    }
}

struct LegendItem<Swatch: View>: View {
    let title: String
    @ViewBuilder let swatch: Swatch

    var body: some View {
        HStack(spacing: 5) {
            swatch
            Text(title)
        }
    }
}

/// Pattern statistics in a row.
struct StatsRow: View {
    let pattern: HapticPattern

    var body: some View {
        HStack(spacing: 0) {
            stat(HapticCodeFormatter.number(pattern.duration) + " s", "Duration")
            Divider().frame(height: 30)
            stat("\(pattern.tapCount)", "Taps")
            Divider().frame(height: 30)
            stat("\(pattern.rumbleCount)", "Rumbles")
            Divider().frame(height: 30)
            stat("\(pattern.watchHapticSequence().steps.count)", "Watch steps")
        }
    }

    private func stat(_ value: String, _ title: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.weight(.semibold).monospacedDigit())
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// The DSL source of a pattern with syntax colors.
struct CodeCard: View {
    let pattern: HapticPattern
    @State private var copied = false

    var body: some View {
        Card(title: "Swift", systemImage: "chevron.left.forwardslash.chevron.right") {
            ScrollView(.horizontal, showsIndicators: false) {
                Text(CodeHighlighter.highlight(pattern.swiftCode))
                    .font(.system(size: 13, design: .monospaced))
                    .lineSpacing(3)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(12)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Button {
                UIPasteboard.general.string = pattern.swiftCode
                copied = true
            } label: {
                Label(copied ? "Copied" : "Copy Code", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.bordered)
        }
        .onChange(of: pattern) { _, _ in copied = false }
    }
}
