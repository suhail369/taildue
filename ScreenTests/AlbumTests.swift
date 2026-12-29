import XCTest

/// The doses on a pet's page: two as stickers, the ones before them when asked for, and the place for the next one.
final class AlbumTests: ScreenTest {
    func testOlderDosesAreOneTapAway() {
        openPage(of: "Simba")
        see("10 Jun 2029")
        see("8 Jun 2028")
        dontSee("1 June 2027")
        tap("Show 2 older")
        see("1 June 2027")
        see("30 May 2026")
    }

    /// Without a date the page says so, and asks for it. It must never look as if everything were done.
    func testWithoutADateThePlaceAsksForIt() {
        openPage(of: "Simba")
        see("Not entered")
        see("No next date. Ask your vet")
        tap("Add the next date")
        see("DHPP")
    }

    func testAnArchivedPetHasNoPlaceForANextDose() {
        openPage(of: "Moti", isArchived: true)
        see("Archived on 20 January 2030")
        see("1 Jul 2029")
        for words in ["Next due", "Record as given", "More for Rabies", "Add a photo", "Weight"] { dontSee(words) }
    }

    /// The leaf of the calendar repeats the date for the eye only.
    func testARowIsReadOutOnce() {
        open(.crowd)
        let row = button("Tricat")
        reach(row)
        XCTAssertEqual(row.label, "Tricat, Princess Cinnamon, due 3 February 2031")
    }

    private func openPage(of pet: String, isArchived: Bool = false) {
        open(.crowd)
        app.tabBars.buttons["Pets"].tap()
        if isArchived { tap("Archived pets") }
        tap(pet)
        see("Delete \(pet)")
    }
}
