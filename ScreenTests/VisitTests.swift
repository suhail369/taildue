import XCTest

final class VisitTests: ScreenTest {
    /// One trip to the vet with both pets, recorded in one go.
    func testOneVisitForTwoPets() {
        open(.family)
        tap("Add")
        tap("Record a visit")
        see("Which pets were seen?")
        for pet in ["Bruno", "Kaju"] where !button(pet).isSelected { tap(pet) }
        tap("Today")
        tap("Next")
        see("What did each pet get?")
        // What is due is ticked already. Kaju is written first, and did not get her Deworming this time.
        let deworming = app.buttons["Deworming"].firstMatch
        XCTAssert(deworming.waitForExistence(timeout: 5) && deworming.isSelected, "What is due should be ticked")
        deworming.tap()
        tap("Next")
        see("What next dates did the vet write?")
        see("Rabies for Kaju")
        tap("1 year")
        see("Rabies for Bruno")
        tap("3 years")
        tap("Record 2 doses")
        see("2 doses recorded")
        leaveSavedPage()

        // Each pet has its own next date, and what was not given is still due.
        see("Deworming, Kaju, due 14 June 2030")
        dontSee("Overdue")
        app.tabBars.buttons["Pets"].tap()
        tap("Vaccination card for Kaju")
        see("Next due 10 Jun 2031")
        app.navigationBars.buttons["BackButton"].tap()
        tap("Vaccination card for Bruno")
        see("Next due 10 Jun 2033")
    }
}
