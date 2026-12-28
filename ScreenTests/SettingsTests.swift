import XCTest

final class SettingsTests: ScreenTest {
    func testHindiAndBack() {
        open(.family)
        app.tabBars.buttons["Settings"].tap()
        tap("हिन्दी")
        let due = app.tabBars.buttons.element(boundBy: 0)
        XCTAssertNotEqual(due.label, "Due")
        due.tap()
        see("बाकी")
        see("Kaju")

        // The choice is still there after closing the app.
        open(nil)
        XCTAssertNotEqual(app.tabBars.buttons.element(boundBy: 0).label, "Due")
        app.tabBars.buttons.element(boundBy: 3).tap()
        tap("English")
        XCTAssert(app.tabBars.buttons["Due"].waitForExistence(timeout: 5))
    }

    func testTurningOnReminders() {
        open(.family)
        guard app.buttons["Turn on reminders"].waitForExistence(timeout: 8) else { return XCTFail("The app does not offer reminders") }
        tap("Turn on reminders")
        let phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        XCTAssert(phone.buttons["Allow"].waitForExistence(timeout: 10), "The phone did not ask")
        phone.buttons["Allow"].tap()
        dontSee("Reminders are off")
        app.tabBars.buttons["Settings"].tap()
        see("Next: ")
    }
}
