import SwiftUI

@main
struct HapticWatchApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView(scene: ScreenshotScene.current)
        }
    }
}
