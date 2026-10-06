import HapticKit
import SwiftUI

/// Every built-in pattern with a small timeline and a play button.
struct LibraryView: View {
    let model: PlaygroundModel
    @State private var reduceHaptics = false

    var body: some View {
        List {
            Section {
                ForEach(HapticPattern.builtIns) { pattern in
                    NavigationLink(value: Route.pattern(pattern)) {
                        PatternRow(model: model, pattern: pattern)
                    }
                }
            } header: {
                Text("Built-in patterns")
            }

            Section {
                NavigationLink(value: Route.builder) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Pattern Builder")
                            Text("Taps, pauses and rumbles, with live code")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "slider.horizontal.3")
                            .foregroundStyle(.purple)
                    }
                }
            } header: {
                Text("Make your own")
            }

            Section {
                Toggle(isOn: $reduceHaptics) {
                    Label("Reduce Haptics", systemImage: "hand.raised.fingers.spread")
                }
            } header: {
                Text("Accessibility")
            } footer: {
                if model.engine.supportsHaptics {
                    Text("Plays every pattern at half strength, with shorter rumbles and fewer taps.")
                } else {
                    Text("This device can't play custom haptics. The timelines show what you would feel.")
                }
            }
        }
        .navigationTitle("Haptic Playground")
        .onAppear { reduceHaptics = model.reduceHaptics }
        .onChange(of: reduceHaptics) { _, newValue in model.setReduceHaptics(newValue) }
    }
}

struct PatternRow: View {
    let model: PlaygroundModel
    let pattern: HapticPattern

    var body: some View {
        HStack(spacing: 12) {
            PatternIcon(pattern: pattern)
            VStack(alignment: .leading, spacing: 4) {
                Text(pattern.name)
                    .font(.headline)
                TimelineView(.animation(paused: !model.isPlaying)) { context in
                    HapticTimelineView(
                        pattern: pattern,
                        progress: model.progress(of: pattern, at: context.date),
                        showsGrid: false,
                        showsTimeLabels: false
                    )
                }
                .frame(height: 26)
                Text(pattern.summary)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Button {
                model.play(pattern)
            } label: {
                Image(systemName: "play.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(PatternStyle.of(pattern).tint.gradient, in: Circle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Play \(pattern.name)")
        }
        .padding(.vertical, 4)
    }
}
