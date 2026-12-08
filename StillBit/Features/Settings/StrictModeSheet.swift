import StillBitDesign
import SwiftUI

/// Explains exactly what strict mode costs before it can be turned on.
struct StrictModeSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    IconTile("lock.fill")
                    Text("Before you turn on strict mode")
                        .font(.stillDisplay)
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text("Strict mode makes your blocks hold when willpower doesn't. Here is what you give up:")
                        .font(.body)
                        .foregroundStyle(Theme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        CostRow(icon: "timer", text: "You can't end or shorten a focus session once it starts. You can still make it longer.")
                        CostRow(icon: "calendar.badge.exclamationmark", text: "While a schedule or limit is blocking, you can't turn it off, edit it, or remove apps from its lists.")
                        CostRow(icon: "hand.raised", text: "The blocking screen has no unlock button, only “Close app”.")
                        CostRow(icon: "switch.2", text: "Strict mode itself can only be turned off when nothing is blocking.")
                    }
                    .stillCard(padding: Theme.Space.l)

                    VStack(alignment: .leading, spacing: Theme.Space.xs) {
                        Text("To be honest with you")
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                        Text("iOS always lets you remove StillBit's Screen Time access in Settings, or delete the app, and either lifts every block. Strict mode stops impulses; it can't lock you out of your own iPhone.")
                            .font(.callout)
                            .foregroundStyle(Theme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(Theme.Space.l)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: Theme.Space.xs) {
                    HoldToConfirmButton("Hold to turn on strict mode") {
                        model.setStrictMode(true)
                        dismiss()
                    }
                    Button("Not now") { dismiss() }
                        .buttonStyle(.stillQuiet)
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.vertical, Theme.Space.s)
                .background(Theme.background)
            }
            .stillBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }
}

private struct CostRow: View {
    let icon: String
    let text: LocalizedStringKey
    var body: some View {
        HStack(alignment: .top, spacing: Theme.Space.m) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 28)
                .accessibilityHidden(true)
            Text(text)
                .font(.body)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
