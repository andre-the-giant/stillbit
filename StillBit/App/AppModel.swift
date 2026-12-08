import Foundation
import Observation
import StillBitCore

/// App-wide state: authorization, stored data and what is blocking right now.
@MainActor
@Observable
final class AppModel {
    enum Route: Equatable { case onboarding, permissionLost, main }

    let engine: BlockingEngine
    let auth: any AuthorizationProviding

    private(set) var authStatus: AuthStatus
    private(set) var state: BlockingState
    private(set) var activeSources: Set<BlockSource>
    /// Set by actions that fail, shown as an alert.
    var lastError: BlockingError?

    init(engine: BlockingEngine, auth: any AuthorizationProviding) {
        self.engine = engine
        self.auth = auth
        authStatus = auth.status
        state = engine.store.loadState()
        activeSources = engine.store.appliedSources
    }

    var store: SharedStore { engine.store }
    var now: Date { Date() }

    var route: Route {
        if !state.settings.onboardingDone { return .onboarding }
        return authStatus == .approved ? .main : .permissionLost
    }

    var policy: StrictPolicy {
        StrictPolicy(state: state, activeSources: activeSources, now: now, calendar: engine.calendar)
    }

    /// Re-reads everything. Called on launch, on foreground and after each change.
    func refresh() {
        authStatus = auth.status
        state = store.loadState()
        activeSources = store.appliedSources
    }

    /// Repairs shields and monitoring (missed callbacks, edits from extensions), then refreshes.
    func becameActive() {
        refresh()
        guard authStatus == .approved else { return }
        engine.reconcile()
        refresh()
    }

    // MARK: Authorization

    /// Returns true when access is granted.
    @discardableResult
    func requestAuthorization() async -> Bool {
        do { try await auth.request() } catch { /* refusal is reported by the status */ }
        refresh()
        return authStatus == .approved
    }

    // MARK: Onboarding

    func completeOnboarding(trackingSelection: Data?) {
        var settings = store.settings
        settings.onboardingDone = true
        settings.trackingSelectionData = trackingSelection
        store.settings = settings
        perform { try engine.syncMonitoring() }
    }

    func setTrackingSelection(_ data: Data?) {
        store.settings.trackingSelectionData = data
        perform { try engine.syncMonitoring() }
    }

    // MARK: Helpers

    /// Runs an engine action, records its error, and refreshes the state.
    func perform(_ action: () throws -> Void) {
        do { try action() } catch let error as BlockingError { lastError = error } catch {
            lastError = .scheduling(String(describing: error))
        }
        refresh()
    }
}
