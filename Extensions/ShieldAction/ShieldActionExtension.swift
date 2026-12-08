import ManagedSettings
import StillBitCore
import StillBitScreenTime
import os

/// Blocking-screen buttons. Primary: close the app. Secondary (non-strict only): a 15-minute break.
final class ShieldActionExtension: ShieldActionDelegate {
    private let log = Logger(subsystem: "com.yourwebsquad.stillbit", category: "ShieldAction")

    override func handle(action: ShieldAction, for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(to: action))
    }

    override func handle(action: ShieldAction, for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(to: action))
    }

    override func handle(action: ShieldAction, for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(to: action))
    }

    private func respond(to action: ShieldAction) -> ShieldActionResponse {
        switch action {
        case .primaryButtonPressed:
            return .close
        case .secondaryButtonPressed:
            // The engine re-checks strict mode; a strict block never gets a break.
            do {
                try ScreenTime.makeEngine().startBreak()
                return .defer
            } catch {
                log.error("Break refused: \(String(describing: error), privacy: .public)")
                return .none
            }
        default:
            return .close
        }
    }
}
