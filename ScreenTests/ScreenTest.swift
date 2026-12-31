import XCTest

/// Opens the app and uses it the way an owner does: by the words on the screen.
/// The app for these tests has an ID of its own, so nothing here can reach the records of a real one.
@MainActor class ScreenTest: XCTestCase {
    /// What `ScreenTestStart` in the app puts there first. Today is always Monday 10 June 2030.
    enum Start: String {
        case empty
        /// Kaju's Rabies is 5 days late and her Deworming is due on 14 June. Bruno's Rabies is due on 12 June, and he has a city licence.
        case family
        /// The same, just after a restore that replaced a pet called Moti.
        case restored
        /// Simba's Rabies is due today and has four doses, and his DHPP has no date. Chikoo's Deworming is due tomorrow, Pari has nothing yet, and Moti is archived.
        case crowd
    }

    private(set) lazy var app = XCUIApplication()

    override func setUp() async throws { continueAfterFailure = false }

    static let largestText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    /// Without a start, the app opens with what the test did before, as after closing it.
    /// The region is fixed, so dates are written the same on every computer. The language is not, because then the app's own choice would not count.
    func open(_ start: Start?, with settings: [String] = []) {
        app.launchArguments = (start.map { ["-start", $0.rawValue] } ?? []) + ["-AppleLocale", "en_IN"] + settings
        app.launch()
    }

    // MARK: Looking

    private func labelled(_ words: String, _ how: String) -> NSPredicate { NSPredicate(format: "label \(how) %@", words) }

    func see(_ words: String, file: StaticString = #filePath, line: UInt = #line) {
        let found = app.descendants(matching: .any).matching(labelled(words, "CONTAINS")).firstMatch
        XCTAssert(found.waitForExistence(timeout: 8), "“\(words)” is not on the screen", file: file, line: line)
    }

    /// Call it after something new was seen, so the old screen has had time to go.
    func dontSee(_ words: String, file: StaticString = #filePath, line: UInt = #line) {
        let found = app.descendants(matching: .any).matching(labelled(words, "CONTAINS")).firstMatch
        XCTAssert(found.waitForNonExistence(timeout: 4), "“\(words)” should not be on the screen", file: file, line: line)
    }

    /// Looks at the left edge of the page, where there is nothing but its background.
    func seePage(dark: Bool, _ otherwise: String = "", file: StaticString = #filePath, line: UInt = #line) throws {
        for _ in 0..<10 {
            let corner = try XCTUnwrap(app.screenshot().image.cgImage?.cropping(to: CGRect(x: 4, y: 400, width: 1, height: 1)))
            let picture = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 1, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)
            picture?.draw(corner, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            if try (XCTUnwrap(picture?.data).load(as: UInt8.self) < 80) == dark { return }
            Thread.sleep(forTimeInterval: 0.3)
        }
        XCTFail("The page should be \(dark ? "dark" : "light"). \(otherwise)", file: file, line: line)
    }

    // MARK: Tapping

    /// The first button whose words are these, or start with them, such as "1 year, 10 Jun 2031".
    func button(_ words: String) -> XCUIElement {
        let exact = app.buttons.matching(labelled(words, "==")).firstMatch
        return exact.exists ? exact : app.buttons.matching(labelled(words, "BEGINSWITH")).firstMatch
    }

    func tap(_ words: String, file: StaticString = #filePath, line: UInt = #line) {
        let there = app.buttons.matching(labelled(words, "BEGINSWITH")).firstMatch
        // Far down in a grid, a button is only made when the page is scrolled to it.
        if !there.waitForExistence(timeout: 4) { scroll { there.exists } }
        XCTAssert(there.exists, "There is no button “\(words)”", file: file, line: line)
        let button = button(words)
        reach(button, file: file, line: line)
        XCTAssert(button.isEnabled, "The button “\(words)” cannot be tapped yet", file: file, line: line)
        button.tap()
    }

    /// Scrolls down to it, as an owner would.
    func reach(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        scroll { element.isHittable && isFree(element) }
        XCTAssert(element.isHittable, "\(element) cannot be reached", file: file, line: line)
    }

    /// A tap lands in the middle. With very large text that can be below the screen or under the button at the bottom,
    /// and Apple's `isHittable` still says yes.
    private func isFree(_ element: XCUIElement) -> Bool {
        let middle = CGPoint(x: element.frame.midX, y: element.frame.midY)
        guard app.frame.contains(middle), let page = try? app.snapshot() else { return false }
        func flat(_ part: any XCUIElementSnapshot) -> [any XCUIElementSnapshot] { [part] + part.children.flatMap(flat) }
        let all = flat(page), frame = element.frame, label = element.label
        // The two are rounded differently.
        guard let place = all.lastIndex(where: { $0.label == label && abs($0.frame.midX - frame.midX) < 1 && abs($0.frame.midY - frame.midY) < 1 }) else { return true }
        // What comes later is drawn above it. A wide button that comes later but stands higher is the one at the bottom, and its bar covers everything below it.
        return !all[(place + 1)...].contains {
            guard $0.elementType == .button, !frame.insetBy(dx: -1, dy: -1).contains($0.frame) else { return false }
            return $0.frame.contains(middle) || ($0.frame.width > app.frame.width * 0.8 && $0.frame.minY - 12 < middle.y)
        }
    }

    private func scroll(until isDone: () -> Bool) {
        for _ in 0..<25 {
            if isDone() { return }
            app.swipeUp(velocity: .slow)
        }
    }

    func type(_ text: String, into field: String, file: StaticString = #filePath, line: UInt = #line) {
        let field = app.textFields[field]
        XCTAssert(field.waitForExistence(timeout: 8), "There is no field \(field)", file: file, line: line)
        reach(field, file: file, line: line)
        field.tap()
        field.typeText(text)
    }

    // MARK: Steps that many journeys share

    /// From anywhere under a tab: a tap on the tab that is open already goes back to its first page.
    func openCard(of pet: String, file: StaticString = #filePath, line: UInt = #line) {
        let tab = app.tabBars.buttons["Pets"]
        tab.tap()
        if !app.navigationBars["Pets"].waitForExistence(timeout: 2) { tab.tap() }
        tap(pet, file: file, line: line)
        tap("Vaccination card for \(pet)", file: file, line: line)
    }

    /// The picker is a part of iOS that runs beside the app. The simulator comes with a few photos.
    func choosePhoto() {
        let photos = app.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo,'"))
        XCTAssert(photos.firstMatch.waitForExistence(timeout: 15), "The phone's photos did not open")
        photos.element(boundBy: 1).tap()
    }

    /// The app offers reminders once, after the first date. Whether it still does depends on the tests before.
    func leaveSavedPage(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssert(app.buttons["Undo"].waitForExistence(timeout: 8), "Nothing was saved", file: file, line: line)
        let offer = app.buttons["Not now"]
        if offer.exists { offer.tap() } else { app.buttons["See the due list"].tap() }
        XCTAssert(app.navigationBars["Due"].waitForExistence(timeout: 5), "The due list did not come back", file: file, line: line)
    }
}
