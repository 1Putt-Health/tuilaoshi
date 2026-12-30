import XCTest

/// Chapter 1 as a new player meets it: the road's strip offers its scene,
/// the Monkey King's birth, whose words open their glosses, and once read
/// the strip stops offering it. At the usual text size and the largest.
@MainActor
final class ChapterUITests: XCTestCase {
    func testTheFirstSceneIsRead() throws { try readTheScene("usual") }

    func testTheFirstSceneIsReadAtTheLargestText() throws {
        try readTheScene("largest", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
    }

    func testChapterTwoFollows() throws {
        let app = road(["-reach-stage", "2"])
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "龙宫取宝")).firstMatch.waitForExistence(timeout: 10))
        save(app, "chapter-2-road")
    }

    /// A swipe either way walks. iOS 26 takes a swipe right anywhere as the
    /// way back, unless the road keeps it.
    func testASwipeWalksEitherWay() throws {
        let app = road([])
        let position = app.staticTexts["road.position"], map = app.descendants(matching: .any)["road.map"].firstMatch
        XCTAssertEqual(position.label, "Position 44, 6")
        map.swipeLeft()
        expect(position, "Position 43, 6")
        map.swipeRight()
        expect(position, "Position 44, 6")
        XCTAssertTrue(app.buttons["road.west"].isHittable, "still on the road")
    }

    /// The wait is long because on a busy runner one look at the label takes seconds.
    private func expect(_ position: XCUIElement, _ label: String) {
        wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: position)], timeout: 30)
    }

    private func readTheScene(_ size: String, _ arguments: [String] = []) throws {
        let app = road(arguments)
        let read = app.buttons["chapter.read"]
        XCTAssertTrue(read.waitForExistence(timeout: 10), "the strip should offer the scene")
        XCTAssertTrue(read.isHittable, "the strip should be on screen")
        XCTAssertTrue(app.buttons["road.south"].isHittable, "the whole pad should be on screen")
        save(app, "chapter-1-road-\(size)")
        read.tap()

        let stone = app.buttons.matching(NSPredicate(format: "identifier == 'word' AND label CONTAINS %@", "石头")).firstMatch
        XCTAssertTrue(stone.waitForExistence(timeout: 10), "the scene should open on the stone")
        save(app, "chapter-1-scene-\(size)")
        // A word half under the button counts as hittable, and its tap lands on the button.
        let under = app.buttons["chapter.done"]
        for _ in 0..<12 where !stone.isHittable || stone.frame.maxY > under.frame.minY { app.swipeUp(velocity: .slow) }
        stone.tap()
        XCTAssertTrue(app.buttons["I didn't know it"].waitForExistence(timeout: 5), "the gloss should open")
        save(app, "chapter-1-gloss-\(size)")

        let done = app.buttons["chapter.done"]
        XCTAssertTrue(done.isHittable, "the way on should be on screen")
        done.tap()
        XCTAssertTrue(app.staticTexts["road.position"].waitForExistence(timeout: 10), "back to the road")
        XCTAssertTrue(read.waitForNonExistence(timeout: 5), "a scene read is no longer offered")
    }

    /// The road on a fresh install, silent.
    private func road(_ arguments: [String]) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-fresh-progress", "-quiet"] + arguments
        app.launch()
        XCTAssertTrue(app.staticTexts["camp.due"].waitForExistence(timeout: 60))
        let door = app.buttons["door.road"]
        for _ in 0..<12 where !door.isHittable { app.swipeUp() }
        door.tap()
        XCTAssertTrue(app.staticTexts["road.position"].waitForExistence(timeout: 20), "the road should open")
        return app
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }
}
