import HapticKit
import SwiftUI

/// Scenes used by CI to capture the README screenshots on iPhone.
/// Launch with `-screenshot <scene>`; normal launches are unaffected.
enum ScreenshotScene: String {
    /// The pattern library with a timeline per pattern.
    case library
    /// The heartbeat pattern: its timeline with the playhead on the second beat, and its code.
    case detail
    /// The pattern builder with a rumble selected.
    case builder

    static var current: ScreenshotScene? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-screenshot"), arguments.indices.contains(index + 1) else {
            return nil
        }
        return ScreenshotScene(rawValue: arguments[index + 1])
    }
}

/// Renders one scene with a recording engine (nothing plays) and a frozen playhead, so every capture is the same.
struct ScreenshotView: View {
    let scene: ScreenshotScene

    @State private var model = PlaygroundModel(engine: RecordingHapticEngine())

    var body: some View {
        NavigationStack {
            content
        }
        .hapticEngine(model.engine)
        .task {
            // Tells scripts/screenshots.sh that the scene is on screen.
            let marker = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("screenshot-ready")
            try? await Task.sleep(for: .seconds(1))
            try? scene.rawValue.write(to: marker, atomically: true, encoding: .utf8)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch scene {
        case .library:
            LibraryView(model: model)
        case .detail:
            PatternDetailView(model: model, pattern: .heartbeat)
                .onAppear { model.freeze(.heartbeat, at: 0.4) }
        case .builder:
            let steps = EditableStep.starter
            BuilderView(model: model, steps: steps, selection: steps[4].id)
        }
    }
}
