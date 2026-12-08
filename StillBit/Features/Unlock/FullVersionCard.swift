import StillBitCore
import StillBitDesign
import SwiftUI

/// Settings card: what the user owns, and the way to the unlock screen.
struct FullVersionCard: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var purchases

    var body: some View {
        let access = model.license.access(at: model.now)
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            SectionLabel("StillBit")
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                HStack(spacing: Theme.Space.m) {
                    IconTile(access == .unlocked ? "checkmark.seal" : "leaf")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title(access)).font(.headline).foregroundStyle(Theme.ink)
                        Text(detail(access)).font(.subheadline).foregroundStyle(Theme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if access != .unlocked {
                    Button { model.unlockReason = .settings } label: {
                        Label(buttonTitle(access), systemImage: "lock.open")
                    }
                    .buttonStyle(.stillPrimary)
                }
            }
            .stillCard()
            .accessibilityElement(children: .contain)
        }
    }

    private func title(_ access: License.Access) -> LocalizedStringResource {
        switch access {
        case .unlocked: "Full version"
        case .trial: "Free trial"
        case .trialEnded, .free: "Free version"
        }
    }

    private func detail(_ access: License.Access) -> LocalizedStringResource {
        switch access {
        case .unlocked: "Thank you for supporting a small studio."
        case .trial: "^[\(model.license.trialDaysLeft(at: model.now)) day](inflect: true) left. Everything is unlocked."
        case .trialEnded: "Your trial has ended. One list and focus sessions stay free."
        case .free: "One list and focus sessions. Try everything free for 7 days."
        }
    }

    private func buttonTitle(_ access: License.Access) -> LocalizedStringResource {
        if let price = purchases.unlockProduct?.displayPrice, access != .free { return "Unlock for \(price)" }
        return access == .free ? "Try the full version" : "Unlock the full version"
    }
}
