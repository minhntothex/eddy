import Testing
@testable import Eddy

// Proves Swift Testing runs with Command Line Tools only (no Xcode) before real tests depend on it.
@Test func testTargetLinksAppModule() {
    #expect(EddyApp.self == EddyApp.self)
}
