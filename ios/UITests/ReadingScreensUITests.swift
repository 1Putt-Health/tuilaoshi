import XCTest

/// The Reading screens looked at: the list, a dialogue with a word's gloss,
/// with pinyin and English, in dark mode, at the largest text size, and
/// under a red sky. Each keeps its screenshot.
@MainActor
final class ReadingScreensUITests: XCTestCase {
    func testADialogueIsRead() throws {
        let app = list()
        save(app, "read-list")
        open("在餐厅", in: app)
        let word = app.buttons.matching(identifier: "word").element(boundBy: 2)
        XCTAssertTrue(word.waitForExistence(timeout: 10))
        save(app, "read-text")
        let before = word.frame
        word.tap()
        XCTAssertTrue(app.buttons["I didn't know it"].waitForExistence(timeout: 5), "the gloss should open")
        XCTAssertEqual(word.frame.minY, before.minY, accuracy: 1, "the text holds still as the gloss opens")
        save(app, "read-gloss")
        app.scrollViews.firstMatch.swipeUp()
        save(app, "read-scrolled")
    }

    func testPinyinAndEnglish() throws {
        let app = list()
        open("在餐厅", in: app)
        let pinyin = app.switches["Pinyin"].exists ? app.switches["Pinyin"] : app.buttons["Pinyin"]
        XCTAssertTrue(pinyin.waitForExistence(timeout: 10))
        pinyin.tap()
        (app.switches["English"].exists ? app.switches["English"] : app.buttons["English"]).tap()
        save(app, "read-pinyin-english")
    }

    /// Dark only when the simulator is: XCUIDevice's appearance didn't take on
    /// GitHub's. First run `xcrun simctl ui <id> appearance dark`.
    func testDarkModeStaysReadable() throws {
        let app = list()
        save(app, "read-dark-list")
        open("在餐厅", in: app)
        let word = app.buttons.matching(identifier: "word").element(boundBy: 2)
        XCTAssertTrue(word.waitForExistence(timeout: 10))
        word.tap()
        XCTAssertTrue(app.buttons["gloss.more"].waitForExistence(timeout: 5))
        save(app, "read-dark-gloss")
        app.buttons["gloss.more"].tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 10))
        save(app, "read-dark-more")
    }

    func testTheLargestText() throws {
        let app = list(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        save(app, "read-largest-list")
        open("在餐厅", in: app)
        let word = app.buttons.matching(identifier: "word").firstMatch
        XCTAssertTrue(word.waitForExistence(timeout: 10))
        for _ in 0..<8 where !word.isHittable { app.swipeUp(velocity: .slow) }
        save(app, "read-largest-text")
        word.tap()
        XCTAssertTrue(app.buttons["I didn't know it"].waitForExistence(timeout: 5))
        save(app, "read-largest-gloss")
    }

    /// A journey episode names its speakers apart from their lines.
    func testSpeakersStandBesideTheirLines() throws {
        let app = list(["-reach-stage", "50"])
        open("journey episode", in: app)
        XCTAssertTrue(app.buttons.matching(identifier: "word").firstMatch.waitForExistence(timeout: 10))
        save(app, "read-episode")
        let pinyin = app.switches["Pinyin"].exists ? app.switches["Pinyin"] : app.buttons["Pinyin"]
        pinyin.tap()
        (app.switches["English"].exists ? app.switches["English"] : app.buttons["English"]).tap()
        save(app, "read-episode-pinyin-english")
    }

    func testUnderTheFlamingMountain() throws {
        let app = list(["-reach-stage", "50"])
        save(app, "read-red-list")
        open("在餐厅", in: app)
        XCTAssertTrue(app.buttons.matching(identifier: "word").firstMatch.waitForExistence(timeout: 10))
        save(app, "read-red-text")
    }

    /// The readings on a fresh install, silent.
    private func list(_ arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-fresh-progress", "-quiet"] + arguments
        app.launch()
        XCTAssertTrue(app.staticTexts["camp.due"].waitForExistence(timeout: 60))
        let door = app.buttons["door.read"]
        for _ in 0..<12 where !door.isHittable { app.swipeUp() }
        door.tap()
        XCTAssertTrue(app.cells.firstMatch.waitForExistence(timeout: 20), "there should be readings")
        return app
    }

    private func open(_ title: String, in app: XCUIApplication) {
        let row = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        row.tap()
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        sleep(1) // the painting fades in
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }
}
