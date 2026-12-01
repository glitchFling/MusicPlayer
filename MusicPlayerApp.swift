import SwiftUI

@main
struct MusicPlayerApp: App {
    @State private var launchID = UUID()

    var body: some Scene {
        WindowGroup {
            ContentView { launchID = UUID() }
                .id(launchID)
        }
    }
}
