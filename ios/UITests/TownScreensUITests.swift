import XCTest

/// The Town screens looked at: the list, a town and its further rows, its
/// own screens, and the largest text size. Each keeps its screenshot. For
/// dark mode, first run `xcrun simctl ui <id> appearance dark`.
@MainActor
final class TownScreensUITests: XCTestCase {
    func testChangAnAndItsScreens() throws {
        let app = towns("12")
        save(app, "town-list")
        enter("changan", in: app)
        save(app, "town-changan")

        // Resting is refused or done, and either way says so in sight.
        app.buttons["town.rest"].tap()
        let said = app.staticTexts.matching(NSPredicate(format: "identifier IN {'town.note', 'town.trouble'}")).firstMatch
        XCTAssertTrue(said.waitForExistence(timeout: 5), "resting should say what came of it")
        XCTAssertTrue(said.isHittable, "what came of it should be on screen")
        save(app, "town-rested")

        for (id, name) in [("town.buy", "town-store"), ("quest.changan-baker", "town-notice"),
                           ("town.alms", "town-alms"), ("town.riddle", "town-riddle"), ("town.passport", "town-rescript")] {
            let button = app.buttons[id]
            XCTAssertTrue(button.waitForExistence(timeout: 10), "\(id) should exist")
            reveal(button, in: app)
            if id == "town.alms" { save(app, "town-scrolled") }
            button.tap()
            XCTAssertTrue(app.buttons[id].waitForNonExistence(timeout: 5), "\(id) should open its screen")
            save(app, name)
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
    }

    func testALaterTown() throws {
        let app = towns("50")
        enter("xiliang", in: app)
        save(app, "town-xiliang")
    }

    func testTheLargestText() throws {
        let app = towns("12", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        save(app, "town-largest-list")
        enter("changan", in: app)
        save(app, "town-largest")
        let rest = app.buttons["town.rest"]
        reveal(rest, in: app)
        XCTAssertTrue(rest.isHittable, "the inn should be in reach")
        save(app, "town-largest-services")
    }

    /// The town list on a fresh install that has reached stage, silent.
    private func towns(_ stage: String, _ arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-fresh-progress", "-quiet", "-reach-stage", stage] + arguments
        app.launch()
        XCTAssertTrue(app.staticTexts["camp.due"].waitForExistence(timeout: 60))
        let door = app.buttons["door.towns"]
        for _ in 0..<12 where !door.isHittable { app.swipeUp() }
        door.tap()
        XCTAssertTrue(app.buttons["town.changan"].waitForExistence(timeout: 20), "Chang'an should be open")
        return app
    }

    private func enter(_ town: String, in app: XCUIApplication) {
        let row = app.buttons["town.\(town)"]
        for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        row.tap()
        XCTAssertTrue(app.staticTexts["town.purse"].waitForExistence(timeout: 10), "the town should open")
    }

    /// Scrolls element clear of the bar and of the tiles below.
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        let foot = app.frame.height * 0.8
        for _ in 0..<12 where !element.isHittable || (element.frame.maxY > foot && element.identifier != "town.buy") {
            app.swipeUp(velocity: .slow)
        }
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        sleep(1) // the painting fades in
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }
}
