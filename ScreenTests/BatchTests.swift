import XCTest

/// The batch number and the product name of a dose. Both can be left out, which every other journey does.
final class BatchTests: ScreenTest {
    func testTypingItWhileRecordingADose() {
        open(.family)
        tap("Record as given")
        see("New dose for Kaju")
        tap("Today")
        tap("Add batch number")
        type("A214B03\n", into: "Batch number")
        // The keyboard went on to the next field by itself, and typing works only where the cursor is.
        app.textFields["Product name"].typeText("Rabivax")
        closeKeyboard()
        tap("1 year")
        tap("Record as given")
        XCTAssert(app.buttons["Undo"].waitForExistence(timeout: 8), "Nothing was saved")
        see("A214B03")
        leaveSavedPage()

        // After a new start, so that this is what the phone kept.
        open(nil)
        app.tabBars.buttons["Pets"].tap()
        tap("Vaccination card for Kaju")
        see("Rabivax")
        see("Batch A214B03")
        app.navigationBars.buttons["BackButton"].tap()
        tap("Kaju")
        see("A214B03")
    }

    /// A slip of the finger must not stay for ever, and an owner may find the old stickers much later.
    func testAddingAndCorrectingItLater() {
        open(.family)
        tap("Record as given")
        tap("Today")
        tap("1 year")
        tap("Record as given")
        leaveSavedPage()
        app.tabBars.buttons["Pets"].tap()
        tap("Kaju")
        see("Delete Kaju")

        // The older dose, on the first of the two stickers.
        tapSticker("5 Jun 2029")
        see("Rabies for Kaju")
        see("Given 5 June 2029")
        type("OLD 7", into: "Batch number")
        tap("Save")
        see("Batch OLD 7")

        app.swipeDown()
        // The menu is for the newest dose, and only the Rabies of today gets a number.
        tap("More for Rabies")
        tap("Add batch number")
        see("Given 10 June 2030")
        type("A214B0", into: "Batch number")
        tap("Cancel")
        tap("Keep editing")
        type("8", into: "Batch number")
        tap("Save")
        see("A214B08")
        app.swipeDown()
        tap("More for Rabies")
        tap("Change batch or product")
        see("Given 10 June 2030")
        let field = app.textFields["Batch number"]
        XCTAssertEqual(field.value as? String, "A214B08")
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 7))
        tap("Save")
        see("Batch OLD 7")
        dontSee("A214B08")
    }

    func testInAVisitEachDoseHasItsOwn() {
        open(.family)
        tap("Add")
        tap("Record a visit")
        see("Which pets were seen?")
        for pet in ["Bruno", "Kaju"] where !button(pet).isSelected { tap(pet) }
        tap("Today")
        tap("Next")
        see("What did each pet get?")
        app.buttons["Deworming"].firstMatch.tap()
        tap("Next")
        see("Rabies for Kaju")
        tap("Add batch number")
        type("K1\n", into: "Batch number")
        closeKeyboard()
        tap("1 year")
        see("Rabies for Bruno")
        see("Batch K1")
        tap("Add batch number")
        type("B2\n", into: "Batch number")
        closeKeyboard()
        tap("Record 2 doses")
        see("2 doses recorded")
        leaveSavedPage()
        app.tabBars.buttons["Pets"].tap()
        tap("Vaccination card for Kaju")
        see("Batch K1")
        dontSee("Batch B2")
        app.navigationBars.buttons["BackButton"].tap()
        tap("Vaccination card for Bruno")
        see("Batch B2")
    }

    private func tapSticker(_ day: String) {
        let sticker = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", day)).firstMatch
        XCTAssert(sticker.waitForExistence(timeout: 5), "There is no sticker of \(day)")
        reach(sticker)
        sticker.tap()
    }

    /// With the blue key, which the keyboard has on the last field.
    private func closeKeyboard() {
        app.textFields["Product name"].typeText("\n")
        XCTAssert(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "The keyboard covers what comes next")
    }
}
