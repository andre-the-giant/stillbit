import Foundation

/// Which top-level screen the app shows.
public enum AppRoute: Equatable, Sendable {
    case onboarding
    /// Waiting briefly for iOS to report the real authorization status (it can read
    /// `notDetermined` for a moment at launch).
    case checking
    /// Onboarding was done but Screen Time access is gone (for example after an iOS update).
    case permissionLost
    case main

    /// - Parameter statusSettled: true once the status has been confirmed after launch.
    public static func resolve(onboardingDone: Bool, status: AuthStatus, statusSettled: Bool) -> AppRoute {
        guard onboardingDone else { return .onboarding }
        if status == .approved { return .main }
        return statusSettled ? .permissionLost : .checking
    }
}
