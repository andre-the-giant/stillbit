import StillBitCore
import StillBitDesign
import SwiftUI

/// Why the unlock screen is showing. Sets its headline.
enum UnlockReason: String, Identifiable {
    case lists, schedules, limits, strictMode, widget, trialEnded, settings
    var id: String { rawValue }

    var headline: LocalizedStringResource {
        switch self {
        case .lists: "More than one list is part of the full version."
        case .schedules: "Schedules are part of the full version."
        case .limits: "Daily limits are part of the full version."
        case .strictMode: "Strict mode is part of the full version."
        case .widget: "The daily total is part of the full version."
        case .trialEnded: "Your free trial has ended. Your lists and rules are saved."
        case .settings: "Everything StillBit can do, for the price of a coffee."
        }
    }
}

/// The one place to buy StillBit, start the free trial or restore a purchase.
struct UnlockView: View {
    let reason: UnlockReason
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var purchases
    @Environment(\.dismiss) private var dismiss

    private var license: License { model.state.license }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                header
                features
                story
                actions
            }
            .padding(.horizontal, Theme.Space.m)
            .padding(.bottom, Theme.Space.xl)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        // White icon and ring on a dark disc: visible over any photo.
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Label("Close", systemImage: "xmark")
                    .labelStyle(.iconOnly)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.black.opacity(0.5), in: .circle)
                    .overlay(Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1.5))
                    .frame(width: 44, height: 44)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .padding(Theme.Space.m)
        }
        .onBackdrop()
        .onChange(of: license.isUnlocked) { _, unlocked in if unlocked { dismiss() } }
        .task { if purchases.loadState == .failed { await purchases.loadProducts() } }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            StillMark(size: 44)
            Text("StillBit, for life")
                .font(.stillDisplay)
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Text(reason.headline)
                .font(.title3)
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, Theme.Space.xxl)
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            FeatureRow(icon: "square.stack.3d.up", title: "Unlimited block lists")
            FeatureRow(icon: "calendar.badge.clock", title: "Schedules that run by themselves")
            FeatureRow(icon: "hourglass", title: "Daily time limits")
            FeatureRow(icon: "lock.fill", title: "Strict mode")
            FeatureRow(icon: "apps.iphone", title: "Daily total in the widget")
            Divider().overlay(Theme.hairline)
            Text("Free forever: one list and focus sessions.")
                .font(.footnote)
                .foregroundStyle(Theme.inkSecondary)
        }
        .stillGlassCard()
    }

    private var story: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("A small studio, not a big corporation")
                .font(.headline)
                .foregroundStyle(Theme.ink)
            Text("We're Your Web Squad, a small team in Canada. No investors, no ads, no data to sell. StillBit costs about the price of a coffee, once, and it helps us keep building apps that respect people's lives.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Link(destination: Website.apps) {
                Label("Our other apps", systemImage: "arrow.up.right")
            }
            .buttonStyle(.stillQuiet)
            .accessibilityHint(Text("Opens our website in Safari."))
        }
    }

    @ViewBuilder
    private var actions: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            if case .trial = license.access(at: model.now) {
                Text("Your free trial ends in ^[\(license.trialDaysLeft(at: model.now)) day](inflect: true).")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
            }

            switch purchases.loadState {
            case .loading:
                ProgressView().frame(maxWidth: .infinity, minHeight: 56)
            case .failed:
                Text("Couldn't reach the App Store. Check your connection and try again.")
                    .font(.subheadline).foregroundStyle(Theme.inkSecondary)
                Button { Task { await purchases.loadProducts() } } label: {
                    Label("Try again", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.stillSecondary)
            case .loaded:
                if let product = purchases.unlockProduct {
                    Button { Task { await purchases.buyUnlock() } } label: {
                        Label("Unlock for \(product.displayPrice)", systemImage: "lock.open")
                    }
                    .buttonStyle(.stillPrimary)
                }
                if license.canStartTrial, purchases.trialProduct != nil {
                    Button { Task { await purchases.startTrial() } } label: {
                        Label("Try everything free for \(License.trialDays) days", systemImage: "leaf")
                    }
                    .buttonStyle(.stillSecondary)
                }
            }

            if let notice = purchases.notice {
                Text(notice).font(.footnote).foregroundStyle(Theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("One-time purchase. No subscription. Shared with your family through Family Sharing.")
                .font(.footnote)
                .foregroundStyle(Theme.inkTertiary)
                .fixedSize(horizontal: false, vertical: true)

            Button("Restore purchase") { Task { await purchases.restore() } }
                .buttonStyle(.stillQuiet)
        }
        .disabled(purchases.isPurchasing)
        .opacity(purchases.isPurchasing ? 0.6 : 1)
    }
}

private struct FeatureRow: View {
    let icon: String
    let title: LocalizedStringResource

    var body: some View {
        HStack(spacing: Theme.Space.m) {
            Image(systemName: icon)
                .font(.body.weight(.medium))
                .foregroundStyle(Theme.ink)
                .frame(width: 28)
                .accessibilityHidden(true)
            Text(title).font(.body).foregroundStyle(Theme.ink)
        }
    }
}
