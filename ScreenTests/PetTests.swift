import XCTest

final class PetTests: ScreenTest {
    /// A pet that has died must never be "due" again, and its records must stay.
    func testAnArchivedPetIsNoLongerDue() {
        open(.family)
        see("Overdue by 5 days")
        openPage(of: "Kaju")
        tap("Archive Kaju")
        see("Reminders stop at once")
        confirm("Archive Kaju")
        see("Archived on 10 June 2030")
        app.tabBars.buttons["Due"].tap()
        see("Bruno")
        dontSee("Kaju")

        open(nil)
        see("Bruno")
        dontSee("Kaju")
        openPage(of: "Kaju", isArchived: true)
        see("Rabies")
        tap("Bring Kaju back")
        // The page stays open, and the page of archived pets behind it is not left empty.
        see("Archive Kaju")
        app.navigationBars.buttons["BackButton"].tap()
        see("Kaju, Cat")
        dontSee("Archived pets")
        app.tabBars.buttons["Due"].tap()
        see("Overdue by 5 days")
    }

    func testDeletingSaysWhatGoesAndAsksFirst() {
        open(.family)
        openPage(of: "Bruno")
        tap("Delete Bruno")
        see("This also deletes 1 dose.")
        see("The city licence is deleted too.")
        see("It cannot be undone.")
        confirm("Delete Bruno")
        see("Kaju")
        dontSee("Bruno")
    }

    private func openPage(of pet: String, isArchived: Bool = false) {
        app.tabBars.buttons["Pets"].tap()
        if isArchived { tap("Archived pets") }
        tap(pet)
        see("Delete \(pet)")
    }

    /// The question's button has the same words as the one on the page, and stands in front of it.
    private func confirm(_ words: String) {
        let all = app.buttons.matching(NSPredicate(format: "label == %@", words))
        let answer = all.allElementsBoundByIndex.last { $0.isHittable }
        XCTAssertNotNil(answer)
        answer?.tap()
    }
}
