import XCTest

/// Camp looked at: the painting with the day's ways on at its foot, the
/// page further down, a later region, and the largest text size. Each keeps
/// its screenshot. For dark mode, first run
/// `xcrun simctl ui <id> appearance dark`.
@MainActor
final class CampScreensUITests: XCTestCase {
    func testTheDaysWaysAreAtHand() throws {
        let app = camp("20")
        for id in ["door.road", "door.study", "door.read", "door.towns", "door.talk"] {
            XCTAssertTrue(app.buttons[id].isHittable, "\(id) should be in reach without scrolling")
        }
        let game = app.buttons["camp.chapter"] // only in a build that carries the 3D game
        if game.exists { XCTAssertTrue(game.isHittable, "the 3D game should be in reach without scrolling") }
        sleep(2) // the painting fades in
        save(app, "camp-stage-20")
        let foot = app.buttons["door.road"]
        for (n, id) in ["door.forge", "door.lookup", "door.mock", "paper.web"].enumerated() {
            let row = app.buttons[id]
            for _ in 0..<20 where !row.isHittable || row.frame.maxY > foot.frame.minY { drag(app) }
            XCTAssertTrue(row.isHittable, "\(id) should scroll into reach")
            save(app, "camp-page-\(n + 1)")
        }
        for _ in 0..<4 { app.swipeUp() }
        save(app, "camp-page-end")
    }

    func testAFreshCamp() throws {
        let app = camp("1")
        sleep(2)
        save(app, "camp-fresh")
    }

    func testALateCamp() throws {
        let app = camp("60")
        sleep(2)
        save(app, "camp-stage-60")
        app.buttons["door.study"].tap()
        XCTAssertTrue(app.buttons["mode.review"].waitForExistence(timeout: 10), "study should open")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["door.road"].waitForExistence(timeout: 10), "back at camp")
    }

    func testTheLargestText() throws {
        let app = camp("20", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        sleep(2)
        save(app, "camp-largest")
        for id in ["door.road", "door.talk", "door.party"] {
            let door = app.buttons[id]
            for _ in 0..<15 where !door.isHittable { app.swipeUp(velocity: .slow) }
            XCTAssertTrue(door.isHittable, "\(id) should be in reach")
            save(app, "camp-largest-\(id.dropFirst(5))")
        }
    }

    /// Camp on a fresh install that has reached stage, silent.
    private func camp(_ stage: String, _ arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-fresh-progress", "-quiet", "-reach-stage", stage] + arguments
        app.launch()
        XCTAssertTrue(app.staticTexts["camp.due"].waitForExistence(timeout: 60))
        return app
    }

    /// A short drag that doesn't fling: a swipe carries a small phone past a row.
    private func drag(_ app: XCUIApplication) {
        let page = app.scrollViews.firstMatch
        page.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
            .press(forDuration: 0.05, thenDragTo: page.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)),
                   withVelocity: .default, thenHoldForDuration: 0.1)
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        sleep(1) // a push or a scroll settles
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }
}
