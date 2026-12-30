import XCTest

/// Cutting one sticker out of a photo of a whole page.
final class StickerTests: ScreenTest {
    func testTheDoseGetsItsOwnSticker() {
        openPageOfRabies()
        tap("Cut out a sticker")
        see("Move the photo and pull at the corners")
        let zoom = app.sliders.firstMatch
        XCTAssert(zoom.waitForExistence(timeout: 5), "There is no way to zoom without two fingers")

        // Pulled in by its corner, the frame is another shape, and the page comes closer.
        let before = zoom.normalizedSliderPosition
        pullTopLeftCorner(byX: 90, y: 10)
        XCTAssertNotEqual(zoom.normalizedSliderPosition, before, accuracy: 0.001, "Pulling at the corner did nothing")
        zoom.adjust(toNormalizedSliderPosition: 0.4)

        // The page was opened from this dose, so its sticker is expected to be cut.
        XCTAssertEqual(app.buttons["Which dose is it?"].value as? String, "Rabies, 12 Jun 2029")
        tap("Keep this sticker")
        see("2 of 2")
        see("1 dose added")
        dontSee("Cut out a sticker")

        // The page is still there, and does not ask for dates again.
        app.navigationBars.buttons.firstMatch.tap()
        see("Photo of the dose of 12 June 2029")
        see("Booklet photo 1 of 2")
        XCTAssertEqual(app.buttons["Booklet photo 1 of 2"].value as? String, "Done")
        XCTAssertEqual(app.buttons["Booklet photo 2 of 2"].value as? String, "1 dose added")
    }

    func testAStickerCanWaitForItsDose() {
        openPageOfRabies()
        tap("Cut out a sticker")
        tap("Which dose is it?")
        tap("No dose yet")
        XCTAssertEqual(app.buttons["Which dose is it?"].value as? String, "No dose yet")
        app.sliders.firstMatch.adjust(toNormalizedSliderPosition: 0.4)
        tap("Keep this sticker")
        see("No dates added yet")
        XCTAssert(app.buttons["Add a dose from this photo"].exists)
    }

    func testCancellingChangesNothing() {
        openPageOfRabies()
        tap("Cut out a sticker")
        see("Move the photo and pull at the corners")
        app.navigationBars.buttons["Cancel"].firstMatch.tap()
        see("1 of 1")
        see("1 dose added")
        XCTAssert(app.buttons["Cut out a sticker"].isEnabled)
    }

    /// Bruno's Rabies of last year, with one of the simulator's own photos as the page.
    private func openPageOfRabies() {
        open(.family)
        app.tabBars.buttons["Pets"].tap()
        tap("Bruno")
        tap("Add a photo to the dose of 12 June 2029")
        tap("Choose a photo")
        choosePhoto()
        tap("Photo of the dose of 12 June 2029")
        see("1 of 1")
    }

    /// The frame starts twice as wide as it is high, in the middle.
    private func pullTopLeftCorner(byX x: CGFloat, y: CGFloat) {
        let photo = app.descendants(matching: .any)["The part of the photo that is shown"].firstMatch, wide = photo.frame.width - 40
        let corner = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(CGVector(dx: -wide / 2, dy: -wide / 4))
        corner.press(forDuration: 0.1, thenDragTo: corner.withOffset(CGVector(dx: x, dy: y)))
    }
}
