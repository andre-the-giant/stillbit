import StillBitCore
import StillBitDesign
import StillBitScreenTime
import SwiftUI

@main
struct StillBitApp: App {
    @State private var model = AppModel(engine: ScreenTime.makeEngine(), auth: ScreenTimeAuthorization())

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .tint(Theme.accent)
        }
    }
}
