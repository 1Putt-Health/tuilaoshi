import XCTest

/// Getting about on a slow simulator. CI's shares three processors with
/// everything else on the machine: a look at the screen can take seconds,
/// and now and then a button dims under a tap that then does nothing.
@MainActor
extension XCTestCase {
    /// Moves the page until ready says so, at most this many times, and
    /// stops looking once it does.
    func move(atMost times: Int, until ready: () -> Bool, by step: () -> Void) {
        var left = times
        while left > 0, !ready() {
            step()
            left -= 1
        }
    }

    /// Taps a button and waits for what it opens. A tap that came to nothing
    /// is made once more, which the test's log says; a button that doesn't
    /// work fails both.
    func tap(_ button: XCUIElement, opens opened: XCUIElement) -> Bool {
        button.tap()
        if opened.waitForExistence(timeout: 15) { return true }
        if button.exists, button.isHittable {
            XCTContext.runActivity(named: "The first tap on \(button) came to nothing: tapping again") { _ in button.tap() }
        }
        return opened.waitForExistence(timeout: 30)
    }
}
