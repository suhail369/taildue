import XCTest

/// The simulator has no camera, so a stand-in opens where Apple's would. The question whether TailDue may use it is the phone's own.
final class CameraTests: ScreenTest {
    private let phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    func testThePhoneAsksOnlyWhenTheCameraIsUsed() {
        openBrunosDetails()
        tap("Add a photo")
        XCTAssert(app.buttons["Take a photo"].waitForExistence(timeout: 5), "The camera is not offered")
        XCTAssertFalse(app.buttons["Scan a page"].exists, "A pet is not a page")
        XCTAssertFalse(phone.alerts.firstMatch.exists, "The phone asked before the camera was chosen")
        tap("Take a photo")
        answer("Allow", because: "To take photos of your pet, its booklet and its licence.")
        see("Camera for tests")
        tap("Use Photo")
        see("Move and zoom")
        tap("Use this photo")
        XCTAssert(app.buttons["Crop photo"].waitForExistence(timeout: 8), "The photo was not kept")

        // The second time nothing is asked, and cancelling keeps the photo.
        tap("Change photo")
        tap("Take a photo")
        see("Camera for tests")
        tap("Cancel")
        XCTAssert(app.buttons["Crop photo"].waitForExistence(timeout: 5), "Cancelling the camera took the photo away")
        XCTAssert(app.buttons["Save details"].firstMatch.isEnabled)
    }

    func testAfterANoAPhotoCanStillBeChosen() {
        openBrunosDetails()
        tap("Add a photo")
        tap("Take a photo")
        answer("Don’t Allow", because: "To take photos of your pet, its booklet and its licence.")
        see("TailDue cannot use the camera")
        app.alerts.buttons["Cancel"].tap()

        // The phone asks only once. The app says what can be done instead of doing nothing.
        tap("Add a photo")
        tap("Take a photo")
        see("TailDue cannot use the camera")
        XCTAssert(app.alerts.buttons["Open the phone’s settings"].exists)
        app.alerts.buttons["Choose a photo"].tap()
        choosePhoto()
        see("Move and zoom")
    }

    /// Two pages of the paper booklet, one after another, and one of them for a dose.
    func testPhotographingTheBooklet() {
        openBruno()
        tap("Add photos")
        tap("Take a photo")
        answer("Allow", because: "To take photos of your pet, its booklet and its licence.")
        tap("Use Photo")
        see("Booklet photo 1 of 1")
        tap("Add photos")
        tap("Take a photo")
        tap("Use Photo")
        see("Booklet photo 2 of 2")

        app.swipeDown(velocity: .fast)
        app.swipeDown(velocity: .fast)
        tap("Add a photo")
        see("Choose a photo")
        tap("Add a new photo")
        tap("Take a photo")
        tap("Use Photo")
        see("Photo of the dose of 12 June 2029")
    }

    /// Several pages in one go. All of them must arrive, also when only one was wanted for a dose.
    func testScanningTheBooklet() {
        openBruno()
        tap("Add photos")
        tap("Scan pages")
        answer("Allow", because: "To take photos of your pet, its booklet and its licence.")
        see("Scanner for tests")
        tap("Save")
        see("Booklet photo 3 of 3")

        app.swipeDown(velocity: .fast)
        app.swipeDown(velocity: .fast)
        tap("Add a photo")
        tap("Add a new photo")
        tap("Scan a page")
        tap("Save")
        see("Photo of the dose of 12 June 2029")
        see("Booklet photo 6 of 6")
    }

    func testAfterAFailedScanAPhotoCanBeTaken() {
        openBruno()
        tap("Add photos")
        tap("Scan pages")
        answer("Allow", because: "To take photos of your pet, its booklet and its licence.")
        tap("Break")
        see("The pages could not be scanned")
        app.alerts.buttons["Take a photo"].tap()
        see("Camera for tests")
        tap("Use Photo")
        see("Booklet photo 1 of 1")
    }

    /// As on a phone where the camera was never used.
    override func setUp() async throws {
        try await super.setUp()
        app.terminate()
        app.resetAuthorizationStatus(for: .camera)
    }

    private func openBruno() {
        open(.family)
        app.tabBars.buttons["Pets"].tap()
        tap("Bruno")
    }

    private func openBrunosDetails() {
        openBruno()
        app.navigationBars.buttons["Edit"].tap()
    }

    private func answer(_ button: String, because reason: String) {
        let question = phone.alerts.firstMatch
        XCTAssert(question.waitForExistence(timeout: 8), "The phone did not ask")
        XCTAssert(question.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", reason)).firstMatch.exists, "The phone does not say what the camera is for")
        // A tap is lost while the question is still coming in.
        for _ in 0..<3 where question.exists {
            question.buttons.matching(identifier: button).firstMatch.tap()
            if question.waitForNonExistence(timeout: 3) { return }
        }
        XCTFail("The phone did not take the answer")
    }
}
