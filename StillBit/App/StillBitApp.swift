import StillBitCore
import StillBitDesign
import StillBitScreenTime
import SwiftUI

@main
struct StillBitApp: App {
    private static let sharedAuthorization = ScreenTimeAuthorization()
    @State private var model = AppModel(engine: ScreenTime.makeEngine(), auth: StillBitApp.sharedAuthorization)
    @State private var purchases = Purchases()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(purchases)
                .tint(Theme.accent)
                .task {
                    for await status in Self.sharedAuthorization.statusUpdates() {
                        model.authorizationChanged(status)
                    }
                }
                .task { await purchases.run { model.licenseChanged($0) } }
        }
    }
}
