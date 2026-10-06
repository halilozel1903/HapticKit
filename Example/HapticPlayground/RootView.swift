import HapticKit
import SwiftUI

enum Route: Hashable {
    case pattern(HapticPattern)
    case builder
}

struct RootView: View {
    let model: PlaygroundModel

    var body: some View {
        NavigationStack {
            LibraryView(model: model)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .pattern(let pattern):
                        PatternDetailView(model: model, pattern: pattern)
                    case .builder:
                        BuilderView(model: model)
                    }
                }
        }
        .hapticEngine(model.engine)
        .hapticPreference(model.preference)
    }
}
