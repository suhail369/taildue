import XCTest

final class PhotoTests: ScreenTest {
    /// A photo from the phone's own picker, moved, zoomed, used, and cropped once more.
    func testCroppingAPetsPhoto() {
        open(.family)
        app.tabBars.buttons["Pets"].tap()
        tap("Bruno")
        see("Dog, 7 years and 11 months")
        see("Born 14 June 2022")
        app.navigationBars.buttons["Edit"].tap()
        tap("Add a photo")
        choosePhoto()

        see("Move and zoom")
        let zoom = app.sliders.firstMatch
        XCTAssert(zoom.waitForExistence(timeout: 5), "There is no way to zoom without two fingers")
        zoom.adjust(toNormalizedSliderPosition: 0.6)
        let before = zoom.normalizedSliderPosition
        XCTAssertGreaterThan(before, 0.3)
        let photo = app.descendants(matching: .any)["The part of the photo that is shown"].firstMatch
        photo.pinch(withScale: 0.6, velocity: -1)
        XCTAssertLessThan(zoom.normalizedSliderPosition, before, "The slider does not follow the fingers")
        photo.swipeLeft()
        tap("Use this photo")

        // The form waits until the photo is kept.
        let save = app.buttons["Save details"].firstMatch
        XCTAssert(app.buttons["Crop photo"].waitForExistence(timeout: 8), "The photo was not kept")
        tap("Crop photo")
        see("Move and zoom")
        app.navigationBars.buttons["Cancel"].firstMatch.tap()
        XCTAssert(app.buttons["Crop photo"].waitForExistence(timeout: 5), "Cancel took the photo away")
        XCTAssert(save.isEnabled)
        save.tap()
        XCTAssert(app.navigationBars.buttons["Edit"].waitForExistence(timeout: 5), "The pet was not saved")
    }

    /// The picker is a part of iOS that runs beside the app. The simulator comes with a few photos.
    private func choosePhoto() {
        let photos = app.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo,'"))
        XCTAssert(photos.firstMatch.waitForExistence(timeout: 15), "The phone's photos did not open")
        photos.element(boundBy: 1).tap()
    }
}
