import SwiftUI
import XCTest
@testable import Aura

final class AuraTests: XCTestCase {
    func testRootViewIsAvailable() {
        XCTAssertNotNil(ContentView())
    }
}
