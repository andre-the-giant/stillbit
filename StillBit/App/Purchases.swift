import Foundation
import Observation
import StillBitCore
import StoreKit

/// The App Store side of the license: one non-consumable unlock, and a free 7-day trial set up the way
/// Apple asks for non-subscription apps (a $0 non-consumable named "7-Day Trial").
/// StoreKit keeps entitlements on the device, so this works offline.
@MainActor
@Observable
final class Purchases {
    enum ProductID {
        static let unlock = "com.yourwebsquad.stillbit.unlock"
        static let trial = "com.yourwebsquad.stillbit.trial7"
        static let all = [unlock, trial]
    }

    enum LoadState: Equatable { case loading, loaded, failed }

    private(set) var unlockProduct: Product?
    private(set) var trialProduct: Product?
    private(set) var loadState: LoadState = .loading
    private(set) var isPurchasing = false
    /// Shown under the buttons after a failed or pending purchase.
    var notice: LocalizedStringResource?

    private var onLicense: (@MainActor (License) -> Void)?

    /// Loads products, publishes the current license, then follows transaction updates for the app's lifetime.
    func run(onLicense: @escaping @MainActor (License) -> Void) async {
        self.onLicense = onLicense
        for await result in Transaction.unfinished {
            if case .verified(let t) = result { await t.finish() }
        }
        await refreshLicense()
        await loadProducts()
        for await update in Transaction.updates {
            if case .verified(let t) = update { await t.finish() }
            await refreshLicense()
        }
    }

    func loadProducts() async {
        loadState = .loading
        do {
            let products = try await Product.products(for: ProductID.all)
            unlockProduct = products.first { $0.id == ProductID.unlock }
            trialProduct = products.first { $0.id == ProductID.trial }
            loadState = unlockProduct == nil ? .failed : .loaded
        } catch {
            loadState = .failed
        }
    }

    func refreshLicense() async {
        var license = License()
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result, t.revocationDate == nil else { continue }
            switch t.productID {
            case ProductID.unlock: license.isUnlocked = true
            case ProductID.trial: license.trialStartedAt = t.originalPurchaseDate
            default: break
            }
        }
        onLicense?(license)
    }

    func buyUnlock() async { if let unlockProduct { await purchase(unlockProduct) } }
    func startTrial() async { if let trialProduct { await purchase(trialProduct) } }

    func restore() async {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            try await AppStore.sync()
            await refreshLicense()
        } catch {
            notice = "Couldn't reach the App Store. Check your connection and try again."
        }
    }

    private func purchase(_ product: Product) async {
        isPurchasing = true
        notice = nil
        defer { isPurchasing = false }
        do {
            switch try await product.purchase() {
            case .success(.verified(let t)):
                await t.finish()
                await refreshLicense()
            case .success(.unverified):
                notice = "The App Store couldn't confirm this purchase. Try Restore purchase."
            case .pending:
                notice = "Waiting for approval. StillBit unlocks as soon as it's approved."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            notice = "Couldn't reach the App Store. Check your connection and try again."
        }
    }
}
