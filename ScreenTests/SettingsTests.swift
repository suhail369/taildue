import XCTest

final class SettingsTests: ScreenTest {
    override func tearDown() async throws { XCUIDevice.shared.appearance = .light }

    /// The phone is light first and dark later. A choice in the app counts more, until it is back on automatic.
    func testLightAndDark() throws {
        open(.family)
        app.tabBars.buttons["Settings"].tap()
        try seePage(dark: false)
        tap("Dark")
        try seePage(dark: true)
        // A page that opens above the others follows too.
        tap("Backup")
        see("Choose a folder")
        try seePage(dark: true)

        // The choice is still there after closing the app.
        open(nil)
        app.tabBars.buttons["Settings"].tap()
        try seePage(dark: true)
        XCUIDevice.shared.appearance = .dark
        tap("Light")
        try seePage(dark: false)
        // The first one is about weights, the last one about the language.
        app.buttons.matching(identifier: "Automatic").element(boundBy: 1).tap()
        try seePage(dark: true)
    }

    /// The first change once moved the page by half a screen, because the height of the tiles further up had only been guessed.
    func testThePageStaysWhereItIsWithTheLargestText() throws {
        open(.family, with: Self.largestText)
        app.tabBars.buttons["Settings"].tap()
        let dark = app.buttons["Dark"]
        reach(dark)
        Thread.sleep(forTimeInterval: 1)
        let place = dark.frame
        dark.tap()
        try seePage(dark: true)
        XCTAssert(dark.exists, "The page moved away")
        XCTAssertEqual(dark.frame.minY, place.minY, accuracy: 1, "The page moved")
    }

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
