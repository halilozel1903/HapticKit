import HapticKit
import SwiftUI

struct ContentView: View {
    let scene: ScreenshotScene?

    var body: some View {
        NavigationStack {
            if scene == .play {
                PlayView(pattern: .heartbeat, frozenProgress: 0.4)
            } else {
                PatternList()
            }
        }
        .task {
            guard let scene else { return }
            // Tells scripts/screenshots.sh that the scene is on screen.
            let marker = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("screenshot-ready")
            try? await Task.sleep(for: .seconds(1))
            try? scene.rawValue.write(to: marker, atomically: true, encoding: .utf8)
        }
    }
}

/// Every built-in pattern; tap one to play it.
struct PatternList: View {
    var body: some View {
        List(HapticPattern.builtIns) { pattern in
            NavigationLink(value: pattern) {
                HStack(spacing: 10) {
                    PatternIcon(pattern: pattern, size: 30)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(pattern.name)
                            .font(.system(.body, design: .rounded).weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        HapticTimelineView(pattern: pattern, showsGrid: false, showsTimeLabels: false)
                            .frame(height: 16)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .navigationTitle("Haptics")
        .navigationDestination(for: HapticPattern.self) { pattern in
            PlayView(pattern: pattern)
        }
    }
}

/// One pattern: its timeline, a big play button and what Apple Watch will play.
struct PlayView: View {
    let pattern: HapticPattern
    var frozenProgress: Double?

    @State private var startDate: Date?
    private var engine: LiveHapticEngine { .shared }

    var body: some View {
        let style = PatternStyle.of(pattern)
        let sequence = pattern.watchHapticSequence()
        VStack(spacing: 8) {
            TimelineView(.animation(paused: startDate == nil)) { context in
                HapticTimelineView(pattern: pattern, progress: progress(at: context.date), showsTimeLabels: false)
            }
            .frame(height: 46)

            Button(action: play) {
                Image(systemName: startDate == nil ? "play.fill" : "waveform")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 76, height: 76)
                    .background(style.tint.gradient, in: Circle())
                    .shadow(color: style.tint.opacity(0.6), radius: 10)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Play \(pattern.name)")

            Text("\(sequence.steps.count) \(sequence.steps.count == 1 ? "haptic" : "haptics") · \(HapticCodeFormatter.number(pattern.duration)) s")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
        .navigationTitle(pattern.name)
    }

    private func progress(at date: Date) -> Double? {
        if let frozenProgress { return frozenProgress }
        guard let startDate else { return nil }
        return min(date.timeIntervalSince(startDate) / max(pattern.duration, 0.1), 1)
    }

    private func play() {
        engine.play(pattern)
        let start = Date.now
        startDate = start
        Task {
            try? await Task.sleep(for: .seconds(pattern.duration + 0.15))
            if startDate == start { startDate = nil }
        }
    }
}
