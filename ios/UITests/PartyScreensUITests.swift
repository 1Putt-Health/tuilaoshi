import XCTest

/// The Party screens looked at: the disciples on their painting, a talk
/// that opens the bond's first scene, a duel, and the largest text size.
/// Each keeps its screenshot. For dark mode, first run
/// `xcrun simctl ui <id> appearance dark`.
@MainActor
final class PartyScreensUITests: XCTestCase {
    func testEachDiscipleIsChosenOnThePainting() throws {
        let app = party("50")
        save(app, "party-wukong")
        for name in ["白龙马", "猪八戒", "沙悟净", "孙悟空"] {
            let tag = app.buttons["party.\(name)"]
            XCTAssertTrue(tag.isHittable, "\(name)'s tag should be in reach")
            tag.tap()
            XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5), "\(name)'s bond should show")
            if name == "沙悟净" { save(app, "party-wujing") }
        }
        app.buttons["member.scenes"].tap()
        let scene = app.buttons["member.scene.0"]
        XCTAssertTrue(scene.waitForExistence(timeout: 5))
        XCTAssertLessThan(scene.frame.maxY, app.buttons["member.talk"].frame.minY, "the scenes should scroll into sight")
        save(app, "party-scenes")
    }

    func testBeforeAnyoneJoins() throws {
        let app = party("1")
        app.buttons["party.猪八戒"].tap()
        XCTAssertFalse(app.buttons["member.talk"].isEnabled, "nobody talks before joining")
        save(app, "party-not-joined")
    }

    /// Three good replies in a talk earn the day's points, and the first
    /// scene opens and reads.
    func testATalkOpensTheFirstScene() throws {
        let server = try StubServer(reply: "小兄弟，你今天学习了吗？\nBOND: 2")
        let app = party("50", ["-stub-server", server.url, "-test-token", "ui-test", "-claude.agreed", "YES"])
        app.buttons["member.talk"].tap()
        let input = app.descendants(matching: .any)["talk.input"]
        XCTAssertTrue(input.waitForExistence(timeout: 30), "the talk should open")
        save(app, "party-talk")
        for i in 1...3 {
            input.tap()
            input.typeText("我今天学习了")
            app.buttons["talk.send"].tap()
            let gained = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "today: +\(i * 2)")).firstMatch
            XCTAssertTrue(gained.waitForExistence(timeout: 20), "reply \(i) should raise the bond")
        }
        save(app, "party-talk-later")
        app.buttons["talk.done"].tap()
        let rank = app.staticTexts["member.rank"]
        XCTAssertTrue(rank.waitForExistence(timeout: 10))
        wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "同行"), object: rank)], timeout: 10)
        app.buttons["member.scenes"].tap()
        app.buttons["member.scene.0"].tap()
        XCTAssertTrue(app.staticTexts["火眼金睛"].waitForExistence(timeout: 10), "the scene should open")
        save(app, "party-scene")
        app.buttons["Close"].tap()
        app.buttons["member.duel"].tap()
        XCTAssertTrue(app.buttons["duel.done"].waitForExistence(timeout: 10))
        sleep(3)
        save(app, "party-duel")
    }

    func testTheLargestText() throws {
        let app = party("50", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        save(app, "party-largest")
        let talk = app.buttons["member.talk"]
        for _ in 0..<12 where !talk.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(talk.isHittable, "talking should be in reach")
        save(app, "party-largest-actions")
    }

    /// The party on a fresh install that has reached stage, silent.
    private func party(_ stage: String, _ arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-fresh-progress", "-quiet", "-reach-stage", stage] + arguments
        app.launch()
        XCTAssertTrue(app.staticTexts["camp.due"].waitForExistence(timeout: 60))
        let door = app.buttons["door.party"]
        for _ in 0..<12 where !door.isHittable { app.swipeUp() }
        door.tap()
        XCTAssertTrue(app.staticTexts["member.rank"].waitForExistence(timeout: 20), "the party should open")
        return app
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        sleep(1) // a push or a scroll settles
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }
}
