import HapticKit
import SwiftUI

@main
struct HapticPlaygroundApp: App {
    @State private var model = PlaygroundModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if let scene = ScreenshotScene.current {
                    // Screenshot scenes use a recording engine and a frozen playhead, so every capture is the same.
                    ScreenshotView(scene: scene)
                } else {
                    RootView(model: model)
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}
