import FamilyControls
import StillBitDesign
import StillBitScreenTime
import SwiftUI

/// Four calm steps: welcome, how it works, Screen Time access, optional tracking for the widget.
struct OnboardingView: View {
    enum Step: Int, CaseIterable { case welcome, howItWorks, permission, tracking }

    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: Step = .welcome

    var body: some View {
        VStack(spacing: 0) {
            StepDots(current: step.rawValue, total: Step.allCases.count)
                .padding(.top, Theme.Space.s)

            ZStack {
                switch step {
                case .welcome: WelcomeStep { go(.howItWorks) }
                case .howItWorks: HowItWorksStep { go(.permission) }
                case .permission: PermissionView(mode: .onboarding) { go(.tracking) }
                case .tracking: TrackingStep { data in model.completeOnboarding(trackingSelection: data) }
                }
            }
            .id(step)
            .transition(reduceMotion ? .opacity : .asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)))
        }
        .onBackdrop(textScrim: true)
        .onAppear {
            // Resume at the right place if access was granted in an earlier launch.
            if model.authStatus == .approved && step == .permission { step = .tracking }
        }
    }

    private func go(_ next: Step) {
        withAnimation(Theme.Motion.animation(Theme.Motion.smooth, reduceMotion: reduceMotion)) { step = next }
    }
}

/// Shared scaffold: scrollable content, primary actions pinned at the bottom.
struct OnboardingPage<Content: View, Actions: View>: View {
    @ViewBuilder var content: Content
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) { content }
                    .shadow(color: .black.opacity(0.35), radius: 4, y: 1)
                    .padding(.horizontal, Theme.Space.l)
                    .padding(.top, Theme.Space.xl)
                    .padding(.bottom, Theme.Space.l)
                    .frame(maxWidth: 560, alignment: .leading)
                    .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: Theme.Space.s) { actions }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.m)
                .frame(maxWidth: 560)
        }
    }
}

private struct WelcomeStep: View {
    var next: () -> Void
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        OnboardingPage {
            StillMark(size: 88)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Theme.Space.xl)
                .padding(.bottom, Theme.Space.m)
            Text("Make room for what matters.")
                .font(.stillDisplay)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("StillBit quiets the apps that pull you away, on your terms.")
                .font(.title3)
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        } actions: {
            Button(action: next) { Label("Get started", systemImage: "arrow.right") }.buttonStyle(.stillPrimary)
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared || reduceMotion ? 0 : 12)
        .onAppear { withAnimation(.smooth(duration: 0.6)) { appeared = true } }
    }
}

private struct HowItWorksStep: View {
    var next: () -> Void

    var body: some View {
        OnboardingPage {
            Text("How StillBit works")
                .font(.stillDisplay)
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                FeatureRow(icon: "square.stack.3d.up", title: "Block lists",
                           text: "Pick the apps, categories and websites that distract you.", index: 0)
                FeatureRow(icon: "timer", title: "Focus, schedules, limits",
                           text: "Block now, on a timetable, or once a daily budget is used.", index: 1)
                FeatureRow(icon: "lock.shield", title: "Private by design",
                           text: "Paid once. No account, no ads, no tracking. Everything stays on your iPhone.", index: 2)
            }
            .padding(.top, Theme.Space.xs)
        } actions: {
            Button(action: next) { Label("Continue", systemImage: "arrow.right") }.buttonStyle(.stillPrimary)
        }
    }
}

private struct FeatureRow: View {
    let icon: String
    let title: LocalizedStringKey
    let text: LocalizedStringKey
    let index: Int
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Space.m) {
            IconTile(icon)
            VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                Text(title).font(.headline).foregroundStyle(Theme.ink)
                Text(text).font(.body).foregroundStyle(Theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .opacity(shown ? 1 : 0)
        .offset(y: shown || reduceMotion ? 0 : 10)
        .onAppear {
            withAnimation(.smooth(duration: 0.4).delay(0.1 + Theme.Motion.staggerStep * Double(index) * 2)) { shown = true }
        }
    }
}

private struct TrackingStep: View {
    var finish: (Data?) -> Void
    @State private var selection = FamilyActivitySelection()
    @State private var showPicker = false

    private var hasSelection: Bool {
        !selection.categoryTokens.isEmpty || !selection.applicationTokens.isEmpty
    }

    var body: some View {
        OnboardingPage {
            IconTile("chart.bar.xaxis")
            Text("See today's total in the widget")
                .font(.stillDisplay)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Optional. Select all apps and categories once, and StillBit will show your approximate screen time today, to the nearest 15 minutes.")
                .font(.body)
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("In the list, select every category.")
                .font(.callout)
                .foregroundStyle(Theme.inkSecondary)
            if hasSelection {
                Label("Selection saved", systemImage: "checkmark.circle.fill")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Theme.calm)
                    .transition(.opacity)
            }
        } actions: {
            if hasSelection {
                Button { finish(SelectionCoding.encode(selection)) } label: { Label("Finish", systemImage: "checkmark") }
                    .buttonStyle(.stillPrimary)
                Button("Change selection") { showPicker = true }
                    .buttonStyle(.stillQuiet)
            } else {
                Button { showPicker = true } label: { Label("Choose what to track", systemImage: "chart.bar.xaxis") }
                    .buttonStyle(.stillPrimary)
                Button("Skip for now") { finish(nil) }
                    .buttonStyle(.stillQuiet)
            }
        }
        .familyActivityPicker(isPresented: $showPicker, selection: $selection)
        .sensoryFeedback(.success, trigger: hasSelection) { _, new in new }
    }
}

/// Page indicator, read by VoiceOver as "Step 2 of 4".
struct StepDots: View {
    let current: Int
    let total: Int

    var body: some View {
        HStack(spacing: Theme.Space.xs) {
            ForEach(0..<total, id: \.self) { i in
                Capsule()
                    .fill(i == current ? Theme.accent : Theme.hairline)
                    .frame(width: i == current ? 22 : 7, height: 7)
            }
        }
        .animation(Theme.Motion.snappy, value: current)
        .accessibilityElement()
        .accessibilityLabel(Text("Step \(current + 1) of \(total)"))
    }
}
