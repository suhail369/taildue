import XCTest

/// The first minute. If this fails, a new owner cannot use the app at all.
final class FirstPetTests: ScreenTest {
    func testFirstPetWithItsNewestVaccine() { addFirstPet() }

    /// Everything can still be read and reached when each word is three times as large.
    func testFirstPetWithTheLargestText() { addFirstPet(with: Self.largestText) }

    private func addFirstPet(with settings: [String] = []) {
        open(.empty, with: settings)
        see("Your pet’s booklet, on your phone")
        tap("Start with one pet")
        // With the largest text the keyboard leaves no room to scroll to the animals, so it is closed first.
        type("Moti\n", into: "Name")
        tap("Dog")
        tap("Next")
        see("What was Moti’s last vaccine or treatment?")
        tap("Rabies")
        tap("Today")
        tap("Next")
        see("What next date did the vet write?")
        tap("1 year")
        see("10 June 2031")
        tap("Record as given")
        leaveSavedPage()
        see("10 June 2031")

        // Closed and opened again, everything is still there.
        open(nil, with: settings)
        see("Moti")
        see("10 June 2031")
    }

    /// Nothing typed is lost when the phone rings halfway.
    func testHalfFinishedPetIsStillThere() {
        open(.empty)
        tap("Start with one pet")
        type("Moti", into: "Name")
        tap("Dog")
        tap("Next")
        see("What was Moti’s last vaccine or treatment?")
        tap("Rabies")
        app.terminate()

        open(nil)
        see("Moti")
        tap("Continue")
        see("What was Moti’s last vaccine or treatment?")
        XCTAssert(button("Rabies").isSelected, "The vaccine that was chosen is gone")
    }
}
