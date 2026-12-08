import StillBitCore
import StillBitDesign
import StillBitScreenTime
import SwiftUI

@main
struct StillBitApp: App {
    private static let sharedAuthorization = ScreenTimeAuthorization()
    @State private var model = AppModel(engine: ScreenTime.makeEngine(), auth: StillBitApp.sharedAuthorization)

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .tint(Theme.accent)
                .task {
                    for await status in Self.sharedAuthorization.statusUpdates() {
                        model.authorizationChanged(status)
                    }
                }
        }
    }
}
