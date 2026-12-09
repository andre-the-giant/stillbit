import StillBitCore
import StillBitDesign
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            switch model.route {
            case .onboarding:
                OnboardingView()
                    .transition(.opacity)
            case .checking:
                ZStack { StillMark(size: 64) }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onBackdrop()
                    .accessibilityElement()
                    .accessibilityLabel(Text("Checking Screen Time access"))
            case .permissionLost:
                PermissionView(mode: .lost)
                    .onBackdrop(textScrim: true)
                    .transition(.opacity)
            case .main:
                MainView()
                    .transition(.opacity)
            }
        }
        .animation(Theme.Motion.animation(Theme.Motion.smooth, reduceMotion: reduceMotion), value: model.route)
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { model.becameActive() }
        }
    }
}
