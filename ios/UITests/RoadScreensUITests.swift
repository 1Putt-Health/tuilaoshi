import XCTest

/// The road looked at: a later region, the lair, the grammar gate and the
/// largest text size, each kept as a screenshot. ChapterUITests holds the
/// fresh road and its swipes.
@MainActor
final class RoadScreensUITests: XCTestCase {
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

    private func save(_ app: XCUIApplication, _ name: String) {
        sleep(1)
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }
}
