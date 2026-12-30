import XCTest

/// The road looked at: its painting with the pad under it, a later region,
/// a crossing's sheet, the grammar gate and the largest text size, each
/// kept as a screenshot; and a swipe either way walks instead of leaving.
@MainActor
final class RoadScreensUITests: XCTestCase {
    func testASwipeWalksEitherWay() throws {
        let app = road(["-fresh-progress"])
        save(app, "road-fresh")
        let position = app.staticTexts["road.position"], map = app.descendants(matching: .any)["road.map"].firstMatch
        XCTAssertEqual(position.label, "Position 44, 6")
        // iOS 26 takes a swipe right anywhere as the way back, unless the
        // road keeps it.
        map.swipeLeft()
        expect(position, "Position 43, 6")
        map.swipeRight()
        expect(position, "Position 44, 6")
        XCTAssertTrue(app.buttons["road.west"].isHittable, "still on the road")
    }

    func testALaterRegion() throws {
        let app = road(["-fresh-progress", "-reach-stage", "20"])
        for _ in 0..<4 { app.buttons["road.west"].tap() }
        save(app, "road-stage-20")
    }

    func testTheGrammarGate() throws {
        let app = road(["-fresh-progress", "-signed-out", "-at-lair"])
        save(app, "road-lair")
        app.buttons["road.west"].tap()
        XCTAssertTrue(app.staticTexts["gate.round"].waitForExistence(timeout: 10), "the gate should open")
        save(app, "road-gate")
    }

    func testTheLargestText() throws {
        let app = road(["-fresh-progress", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        for way in ["north", "south", "east", "west"] {
            XCTAssertTrue(app.buttons["road.\(way)"].isHittable, "\(way) should be in reach")
        }
        save(app, "road-largest")
    }

    /// The road, silent, once it is drawn.
    private func road(_ arguments: [String]) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-quiet"] + arguments
        app.launch()
        XCTAssertTrue(app.staticTexts["camp.due"].waitForExistence(timeout: 60))
        let door = app.buttons["door.road"]
        for _ in 0..<12 where !door.isHittable { app.swipeUp() }
        door.tap()
        XCTAssertTrue(app.staticTexts["road.position"].waitForExistence(timeout: 20), "the road should open")
        sleep(1) // the push settles
        return app
    }

    private func expect(_ position: XCUIElement, _ label: String) {
        wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: position)], timeout: 5)
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        sleep(1)
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }
}
