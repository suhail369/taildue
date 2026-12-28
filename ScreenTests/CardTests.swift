import XCTest

final class CardTests: ScreenTest {
    /// The number may be a vet's own mobile, and the photo of a licence may show an address.
    /// So both are off until the owner says yes, and one yes is not a yes for the next person.
    func testPrivatePartsAreOffAgainAfterSharing() {
        open(.family)
        app.tabBars.buttons["Pets"].tap()
        tap("Vaccination card for Bruno")
        see("Rabies")
        see("Born 14 June 2022")
        see("Age on 10 June 2030: 7 years and 11 months")
        tap("Share as PDF")
        let phone = toggle("Vet’s phone number"), licence = toggle("City licence")
        XCTAssert(phone.waitForExistence(timeout: 8) && licence.exists)
        XCTAssertEqual(phone.value as? String, "0")
        XCTAssertEqual(licence.value as? String, "0")

        reach(licence)
        licence.switches.firstMatch.tap()
        XCTAssertEqual(licence.value as? String, "1")
        XCTAssertEqual(phone.value as? String, "0")
        tap("Share PDF")
        let places = app.otherElements["ActivityListView"]
        XCTAssert(places.waitForExistence(timeout: 15), "The list of places to send it to did not open")
        // Pulled down, the way an owner closes it.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        XCTAssert(places.waitForNonExistence(timeout: 8))
        XCTAssertEqual(licence.value as? String, "0", "The licence would go to the next person too")
        XCTAssertEqual(phone.value as? String, "0")
    }

    private func toggle(_ words: String) -> XCUIElement { app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch }
}
