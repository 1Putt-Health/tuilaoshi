import UIKit
import XCTest
@testable import TuiLaoShi

/// The full-screen paintings: what of a wide one a tall screen shows.
@MainActor
final class PaintedTests: XCTestCase {
    func testAPaintingSlidesToItsFocusAndNoFurtherThanItsEdges() {
        XCTAssertEqual(PaintedBackdrop.slide(0.5, width: 900, screen: 400), 0)
        XCTAssertEqual(PaintedBackdrop.slide(0.7, width: 900, screen: 400), -180, accuracy: 0.01)
        XCTAssertEqual(PaintedBackdrop.slide(0.95, width: 900, screen: 400), -250, "the right edge holds")
        XCTAssertEqual(PaintedBackdrop.slide(0.05, width: 900, screen: 400), 250, "the left edge holds")
        XCTAssertEqual(PaintedBackdrop.slide(0.9, width: 400, screen: 400), 0, "nothing to spare")
    }

    func testEveryPlaceTheTravellersAreKnownHasItsVista() {
        XCTAssertEqual(PilgrimBackdrop.party.count, 24)
        for region in PilgrimBackdrop.party.keys {
            XCTAssertNotNil(UIImage(named: "vista-\(region)"), region)
        }
    }
}
