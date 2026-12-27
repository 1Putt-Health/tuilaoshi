import XCTest

/// The Study screen looked at: a card before and after its answer, one
/// typed, in dark mode, at the largest text size, under a red sky, and the
/// session's end. Each keeps its screenshot.
@MainActor
final class StudyScreensUITests: XCTestCase {
    override func tearDown() async throws { XCUIDevice.shared.appearance = .light }

    func testAReviewToItsEnd() throws {
        let app = study("review")
        let show = app.buttons["Show answer"]
        XCTAssertTrue(show.waitForExistence(timeout: 10))
        save(app, "study-review-asked")
        show.tap()
        XCTAssertTrue(app.buttons["Good"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Read aloud"].isHittable, "the card's own buttons fit above the ratings")
        XCTAssertLessThanOrEqual(app.buttons["Read aloud"].frame.maxY, app.buttons["Good"].frame.minY)
        save(app, "study-review-answered")
        for _ in 0..<30 where !app.staticTexts["Session done"].exists {
            if app.buttons["Good"].exists { app.buttons["Good"].tap() } else if show.exists { show.tap() }
        }
        XCTAssertTrue(app.staticTexts["Session done"].waitForExistence(timeout: 5))
        save(app, "study-done")
    }

    func testATypedAnswer() throws {
        let app = study("production")
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        save(app, "study-typing")
        field.typeText("书\n")
        XCTAssertTrue(app.buttons["Good"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["card.prompt"].isHittable, "the prompt stays in view with the answer")
        save(app, "study-typed")
    }

    func testDarkModeStaysReadable() throws {
        let app = study("production", dark: true)
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 10))
        save(app, "study-dark")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["mode.review"].waitForExistence(timeout: 5))
        save(app, "study-dark-back")
    }

    func testTheOtherModes() throws {
        for mode in ["listening", "sentence"] {
            let app = study(mode)
            _ = app.buttons["Show answer"].waitForExistence(timeout: 5) // or nothing is due
            save(app, "study-\(mode)")
        }
    }

    func testTheLargestText() throws {
        let app = study("review", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let show = app.buttons["Show answer"]
        XCTAssertTrue(show.waitForExistence(timeout: 10))
        save(app, "study-largest-asked")
        show.tap()
        XCTAssertTrue(app.buttons["Easy"].waitForExistence(timeout: 5))
        save(app, "study-largest-answered")
    }

    func testUnderTheFlamingMountain() throws {
        let app = study("review", ["-reach-stage", "50"])
        XCTAssertTrue(app.buttons["Show answer"].waitForExistence(timeout: 20))
        save(app, "study-red-sky")
    }

    /// Study in one mode on a fresh install, silent.
    private func study(_ mode: String, _ arguments: [String] = [], dark: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-fresh-progress", "-quiet"] + arguments
        app.launch()
        XCTAssertTrue(app.staticTexts["camp.due"].waitForExistence(timeout: 60))
        if dark {
            XCUIDevice.shared.appearance = .dark // once it runs: set before, it didn't take
            save(app, "study-dark-camp")
        }
        for id in ["door.study", "mode.\(mode)"] {
            let button = app.buttons[id]
            XCTAssertTrue(button.waitForExistence(timeout: 10), "\(id) should exist")
            for _ in 0..<12 where !button.isHittable { app.swipeUp() }
            button.tap()
        }
        return app
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        sleep(1) // the painting fades in
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }
}
