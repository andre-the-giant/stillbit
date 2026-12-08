import Testing
@testable import StillBitCore

@Suite struct AppRouteTests {
    @Test func onboardingComesFirst() {
        for status in [AuthStatus.notDetermined, .denied, .approved] {
            #expect(AppRoute.resolve(onboardingDone: false, status: status, statusSettled: true) == .onboarding)
        }
    }

    @Test func approvedGoesStraightToMain() {
        #expect(AppRoute.resolve(onboardingDone: true, status: .approved, statusSettled: false) == .main)
    }

    @Test func lostPermissionWaitsForTheStatusToSettle() {
        #expect(AppRoute.resolve(onboardingDone: true, status: .notDetermined, statusSettled: false) == .checking)
        #expect(AppRoute.resolve(onboardingDone: true, status: .notDetermined, statusSettled: true) == .permissionLost)
        #expect(AppRoute.resolve(onboardingDone: true, status: .denied, statusSettled: true) == .permissionLost)
    }
}
