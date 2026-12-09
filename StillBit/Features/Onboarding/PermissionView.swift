import StillBitDesign
import SwiftUI
import UIKit

/// Asks for Screen Time access. Used in onboarding and, if access is lost later, on its own.
struct PermissionView: View {
    enum Mode { case onboarding, lost }

    let mode: Mode
    var granted: () -> Void = {}

    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var isRequesting = false
    @State private var refused = false

    var body: some View {
        OnboardingPage {
            IconTile(mode == .lost ? "exclamationmark.shield" : "hourglass")
            Text(mode == .lost ? "Screen Time access is off" : "Allow Screen Time access")
                .font(.stillDisplay)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(mode == .lost
                 ? "iOS turned off StillBit's Screen Time access. This can happen after an iOS update. Your lists and schedules are safe, but nothing is blocked until you allow access again."
                 : "StillBit uses Apple's Screen Time to block apps. iOS will ask you to confirm with Face ID or your passcode.")
                .font(.body)
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Label("StillBit never sees which apps you use. iOS keeps that private.", systemImage: "eye.slash")
                .font(.callout)
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if refused || mode == .lost {
                RefusalCard(showSteps: refused || mode == .lost)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        } actions: {
            Button {
                Task { await request() }
            } label: {
                if isRequesting {
                    Label { Text("Allow access") } icon: { ProgressView().tint(Theme.onAccent) }
                } else if refused {
                    Label("Try again", systemImage: "arrow.clockwise")
                } else {
                    Label("Allow access", systemImage: "hourglass")
                }
            }
            .buttonStyle(.stillPrimary)
            .disabled(isRequesting)

            if refused || mode == .lost {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(.stillQuiet)
            }
        }
        .sensoryFeedback(.error, trigger: refused) { _, new in new }
        .onAppear {
            if mode == .onboarding && model.authStatus == .approved { granted() }
        }
    }

    private func request() async {
        isRequesting = true
        let ok = await model.requestAuthorization()
        isRequesting = false
        withAnimation(Theme.Motion.smooth) { refused = !ok }
        if ok {
            if mode == .lost { model.becameActive() }
            granted()
        }
    }
}

private struct RefusalCard: View {
    let showSteps: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("StillBit can't block anything without Screen Time access.")
                .font(.headline)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Tap Try again and confirm with Face ID or your passcode. If no prompt appears, open Settings › Screen Time and allow StillBit, then come back.")
                .font(.callout)
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .stillGlassCard(padding: Theme.Space.m)
        .accessibilityElement(children: .combine)
    }
}
