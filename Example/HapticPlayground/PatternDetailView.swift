import HapticKit
import SwiftUI
import UIKit

/// One pattern: a large timeline, its numbers, its DSL code and what it compiles to.
struct PatternDetailView: View {
    let model: PlaygroundModel
    let pattern: HapticPattern

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 14) {
                    PatternIcon(pattern: pattern, size: 52)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(pattern.name)
                            .font(.title2.bold())
                        Text(PatternStyle.of(pattern).blurb)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }

                TimelineCard(model: model, pattern: pattern)

                StatsRow(pattern: pattern)
                    .padding(.vertical, 12)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                CodeCard(pattern: pattern)

                CompiledCard(pattern: pattern)
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(pattern.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// What the pattern becomes on each platform.
struct CompiledCard: View {
    let pattern: HapticPattern

    var body: some View {
        let description = pattern.coreHapticsDescription()
        let watch = pattern.watchHapticSequence()
        Card(title: "Compiled", systemImage: "cpu") {
            VStack(alignment: .leading, spacing: 6) {
                Text("Core Haptics · iPhone")
                    .font(.subheadline.weight(.semibold))
                Text(coreHapticsSummary(description))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                Text("WatchKit · Apple Watch")
                    .font(.subheadline.weight(.semibold))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(watch.steps.enumerated()), id: \.offset) { _, step in
                            VStack(spacing: 2) {
                                Text(step.haptic.displayName)
                                    .font(.caption.weight(.medium))
                                Text(HapticCodeFormatter.number(step.time) + " s")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(.quaternary, in: Capsule())
                        }
                    }
                }
            }
            if let feedback = pattern.systemFeedback {
                Divider()
                Label("sensoryFeedback(.\(feedback.rawValue))", systemImage: "iphone.radiowaves.left.and.right")
                    .font(.footnote.monospaced())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func coreHapticsSummary(_ description: CoreHapticsDescription) -> String {
        let transient = description.events.filter { $0.type == .transient }.count
        let continuous = description.events.count - transient
        let curves = description.parameterCurves.count
        return "\(transient) transient, \(continuous) continuous, \(curves) intensity \(curves == 1 ? "curve" : "curves")"
    }
}
