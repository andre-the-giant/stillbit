import FamilyControls
import StillBitCore
import StillBitDesign
import StillBitScreenTime
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var showStrictSheet = false
    @State private var showStrictLocked = false
    @State private var showTrackingPicker = false
    @State private var trackingSelection = FamilyActivitySelection()

    private var strictOn: Bool { model.state.strictModeOn(at: model.now) }
    private var trackingOn: Bool { model.state.settings.trackingSelectionData != nil && model.isFull }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                FullVersionCard()
                strictCard
                trackingCard
                accessCard
                helpCard
                infoCard
            }
            .padding(.horizontal, Theme.Space.m)
            .padding(.vertical, Theme.Space.s)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .stillBackground()
        .navigationTitle("Settings")
        .sheet(isPresented: $showStrictSheet) { StrictModeSheet() }
        .alert(Text("Strict mode stays on for now"), isPresented: $showStrictLocked) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Something is blocking right now. You can turn strict mode off once every session, schedule and limit has ended.")
        }
        .familyActivityPicker(isPresented: $showTrackingPicker, selection: $trackingSelection)
        .onChange(of: showTrackingPicker) { _, open in
            if !open, !trackingSelection.categoryTokens.isEmpty || !trackingSelection.applicationTokens.isEmpty {
                model.setTrackingSelection(SelectionCoding.encode(trackingSelection))
            }
        }
    }

    private var strictCard: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            SectionLabel("Strict mode")
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                Toggle(isOn: Binding(get: { strictOn }, set: { on in
                    if on { if model.requireFull(.strictMode) { showStrictSheet = true } }
                    else if model.policy.canTurnOffStrictMode { model.setStrictMode(false) }
                    else { showStrictLocked = true }
                })) {
                    Label("Strict mode", systemImage: strictOn ? "lock.fill" : "lock.open")
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .toggleStyle(.still)
                Text(strictOn
                     ? "On. Running blocks can't be cancelled, shortened or unlocked."
                     : "When on, running blocks can't be cancelled, shortened or unlocked from StillBit or the blocking screen.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .stillCard()
        }
    }

    private var trackingCard: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            SectionLabel("Widget")
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                Label(trackingOn ? "Daily total is on" : "Daily total is off", systemImage: "chart.bar.xaxis")
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Text("Shows your approximate screen time today in the widget, to the nearest 15 minutes. Select every category to count everything.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Theme.Space.s) {
                    Button {
                        guard model.requireFull(.widget) else { return }
                        trackingSelection = model.state.settings.trackingSelectionData.map(SelectionCoding.decode) ?? FamilyActivitySelection()
                        showTrackingPicker = true
                    } label: {
                        if trackingOn {
                            Label("Change", systemImage: "slider.horizontal.3")
                        } else {
                            Label("Turn on", systemImage: "power")
                        }
                    }
                    .buttonStyle(.stillSecondary)
                    if trackingOn {
                        Button { model.setTrackingSelection(nil) } label: { Label("Turn off", systemImage: "xmark") }
                            .buttonStyle(.stillSecondary)
                    }
                }
            }
            .stillCard()
        }
    }

    private var accessCard: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            SectionLabel("Screen Time access")
            HStack(spacing: Theme.Space.m) {
                Image(systemName: model.authStatus == .approved ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.title3)
                    .foregroundStyle(model.authStatus == .approved ? Theme.calm : Theme.danger)
                    .accessibilityHidden(true)
                Text(model.authStatus == .approved ? "Allowed" : "Not allowed")
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Spacer()
            }
            .stillCard()
            .accessibilityElement(children: .combine)
        }
    }

    private var helpCard: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            SectionLabel("Help")
            NavigationLink { GuideView() } label: {
                HStack(spacing: Theme.Space.m) {
                    IconTile("book")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("User guide").font(.headline).foregroundStyle(Theme.ink)
                        Text("How to use every feature of StillBit.")
                            .font(.subheadline).foregroundStyle(Theme.inkSecondary)
                    }
                    Spacer(minLength: Theme.Space.xs)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.inkTertiary)
                        .accessibilityHidden(true)
                }
                .stillCard()
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(PressScaleStyle())
        }
    }

    private var infoCard: some View {
        VStack(spacing: 0) {
            InfoRow(title: "Credits", icon: "camera.aperture") { CreditsView() }
            Divider().overlay(Theme.hairline)
            InfoRow(title: "Privacy", icon: "lock.shield") { PrivacyView() }
            Divider().overlay(Theme.hairline)
            InfoRow(title: "About", icon: "info.circle") { AboutView() }
        }
        .stillCard(padding: Theme.Space.m)
    }
}

extension Bundle {
    var shortVersion: String { infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0" }
}
