import Testing
@testable import StillBitCore

@Test func appGroupIdentifierMatchesEntitlements() {
    #expect(AppGroup.identifier == "group.com.yourwebsquad.stillbit")
}
