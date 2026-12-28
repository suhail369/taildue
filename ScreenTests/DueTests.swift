import XCTest

/// From "it is due" to the next date.
final class DueTests: ScreenTest {
    func testRecordingADoseMovesTheNextDate() {
        open(.family)
        see("Overdue by 5 days")
        tap("Record as given")
        see("New dose for Kaju")
        tap("Today")
        tap("1 year")
        tap("Record as given")
        leaveSavedPage()
        see("Bruno")
        dontSee("Overdue")
        // Not being overdue any more is not enough. The new date has to be stored too.
        app.tabBars.buttons["Pets"].tap()
        tap("Vaccination card for Kaju")
        see("Next due 10 Jun 2031")
    }

    func testUndoBringsTheOldDateBack() {
        open(.family)
        tap("Record as given")
        see("New dose for Kaju")
        tap("Today")
        tap("1 year")
        tap("Record as given")
        tap("Undo")
        see("New dose for Kaju")
        tap("Close")
        see("Overdue by 5 days")
    }

    /// A date in the past can be a slip of the finger, so it needs a second yes and is never shown as up to date.
    func testAPassedNextDateNeedsASecondYes() {
        open(.family)
        tap("Record as given")
        see("New dose for Kaju")
        tap("Pick a date")
        tapPreviousMonth()
        tapDay("15 May")
        tap("2 weeks")
        see("has already passed")
        tap("Record as given")
        see("This date has already passed")
        tap("Change the date")
        see("New dose for Kaju")
        tap("Record as given")
        tap("Save as overdue")
        leaveSavedPage()
        see("Overdue by 12 days")
    }

    func testBookingAfterACall() {
        open(.family)
        tap("Call Dr Mehta to book")
        see("Did you book it?")
        // The simulator has no phone. On an iPhone this is the way back from the call.
        see("This device cannot start a call")
        tap("Yes, pick the date")
        see("When is the visit?")
        tapDay("13 June")
        tap("Save the visit")
        XCTAssert(app.navigationBars["Due"].waitForExistence(timeout: 5))
        // After a new start, so that this is the list and not the short message about saving.
        open(nil)
        see("Booked for Thu, 13 Jun")
        // The dose is still not given, so the next step is to record it.
        see("Record as given")
    }

    private func tapPreviousMonth() {
        let arrow = app.buttons["Previous Month"]
        XCTAssert(arrow.waitForExistence(timeout: 5), "The calendar did not open")
        reach(arrow)
        arrow.tap()
    }

    private func tapDay(_ day: String) {
        let there = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", day)).firstMatch
        XCTAssert(there.waitForExistence(timeout: 5), "\(day) is not in the calendar")
        reach(there)
        there.tap()
    }
}
