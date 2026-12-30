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

    /// On the solstice the festival's story is read, and a right answer pays.
    func testAFestivalsQuestionPays() throws {
        let app = camp("12", ["-festival-day", "2026-12-22"])
        open(app, "festival")
        let name = app.descendants(matching: .any)["festival.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10), "the festival should open")
        XCTAssertEqual(name.label, "冬至快乐！")
        save(app, "festival-day")
        let question = app.buttons["festival.question.0"]
        reach(question, app)
        save(app, "festival-questions")
        question.tap()
        let right = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "夜晚最长")).firstMatch
        XCTAssertTrue(right.waitForExistence(timeout: 10), "the choices should show")
        save(app, "festival-asked")
        reach(right, app)
        right.tap()
        let verdict = app.staticTexts["festival.verdict"]
        for _ in 0..<4 where !verdict.waitForExistence(timeout: 3) { app.swipeUp(velocity: .slow) } // below a small phone's fold
        XCTAssertTrue(verdict.waitForExistence(timeout: 10), "the answer should be judged")
        XCTAssertEqual(verdict.label, "Right! +20 铜钱")
        save(app, "festival-answered")
    }

    /// Between festivals the next one is counted down to.
    func testTheNextFestivalIsAhead() throws {
        let app = camp("12", ["-festival-day", "2026-11-23"])
        open(app, "festival")
        let when = app.staticTexts["festival.when"]
        XCTAssertTrue(when.waitForExistence(timeout: 10), "the festival should open")
        XCTAssertEqual(when.label, "22 Dec 2026 · in 29 days")
        save(app, "festival-ahead")
    }

    /// The journey log: a demon opens on its own page, and the stories
    /// reached can be read.
    func testTheJourneyLog() throws {
        let app = camp("12")
        open(app, "log")
        let demon = app.buttons["log.demon.混世魔王"]
        XCTAssertTrue(demon.waitForExistence(timeout: 10), "the bestiary should list the demons")
        save(app, "log-bestiary")
        demon.tap()
        XCTAssertTrue(app.descendants(matching: .any)["demon.portrait"].waitForExistence(timeout: 10), "a demon should open")
        save(app, "log-demon")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let stories = app.buttons["故事 Stories"]
        XCTAssertTrue(stories.waitForExistence(timeout: 10), "back at the log")
        stories.tap()
        XCTAssertTrue(app.descendants(matching: .any)["log.passage.1"].waitForExistence(timeout: 10), "the first story should be unlocked")
        save(app, "log-stories")
    }

    /// Opens one of the places further down camp's page.
    private func open(_ app: XCUIApplication, _ door: String) {
        let row = app.buttons["door.\(door)"], foot = app.buttons["door.road"]
        for _ in 0..<20 where !row.isHittable || row.frame.maxY > foot.frame.minY { drag(app) }
        row.tap()
    }

    /// Scrolls a list until row can be tapped.
    private func reach(_ row: XCUIElement, _ app: XCUIApplication) {
        for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.isHittable, "\(row) should scroll into reach")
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
