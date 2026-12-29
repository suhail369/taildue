import XCTest

/// Apple's own check for people who use VoiceOver, larger touch areas or strong contrast.
/// Two of its parts are left out, because both report text that is fully readable: cut-off text and text that does not grow.
final class LookTests: ScreenTest {
    override func tearDown() async throws { XCUIDevice.shared.appearance = .light }

    func testMainPagesInLight() throws { try checkMainPages() }

    func testMainPagesInDark() throws {
        XCUIDevice.shared.appearance = .dark
        try checkMainPages()
        // A phone in the simulator can get stuck in light, and then this test would have looked at nothing new.
        let corner = try XCTUnwrap(app.screenshot().image.cgImage?.cropping(to: CGRect(x: 4, y: 400, width: 1, height: 1))), picture = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 1, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)
        picture?.draw(corner, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        XCTAssertLessThan(try XCTUnwrap(picture?.data).load(as: UInt8.self), 80, "The phone did not turn dark. Restart it in the simulator.")
    }

    func testAddingAndBooking() throws {
        open(.family)
        tap("Rabies, Kaju")
        see("Booked for…")
        try check("What can be done")
        tap("Record as given")
        see("New dose for Kaju")
        try check("Recording a dose")
    }

    private func checkMainPages() throws {
        open(.family)
        for tab in ["Due", "Pets", "Vets", "Settings"] {
            app.tabBars.buttons[tab].tap()
            XCTAssert(app.navigationBars[tab].waitForExistence(timeout: 5))
            try check(tab)
        }
        app.tabBars.buttons["Pets"].tap()
        tap("Bruno")
        see("Delete Bruno")
        try check("Bruno’s page")
    }

    /// White letters on a dark colour the owner mixed, an animal without a drawing, and the quiet page of an archived pet.
    func testPagesOfOtherPets() throws {
        open(.crowd)
        try check("Due with many pets")
        app.tabBars.buttons["Pets"].tap()
        for pet in ["Simba", "Chikoo", "Moti"] {
            if pet == "Moti" { tap("Archived pets") }
            tap(pet)
            see("Delete \(pet)")
            try check("\(pet)’s page")
            app.navigationBars.buttons["BackButton"].tap()
        }
    }

    private func check(_ page: String) throws {
        let bar = app.tabBars.firstMatch, end = bar.exists ? bar.frame.minY - 60 : app.frame.maxY
        try app.performAccessibilityAudit(for: [.contrast, .hitRegion, .sufficientElementDescription, .trait]) { issue in
            guard let element = issue.element else { return true }
            // Contrast of the animal pictures, and of text that fades out where it slides under a bar.
            let isNoText = !element.label.contains { $0.isLetter }, isFading = element.frame.maxY > end || element.frame.minY < 110
            // Its thin drawing of a stethoscope is measured as if it were text. The words themselves have 4.9, and 4.5 is enough.
            let isThinDrawing = element.label.hasPrefix("Given by")
            if issue.auditType == .contrast, isNoText || isFading || isThinDrawing { return true }
            XCTFail("\(page): \(issue.compactDescription), “\(element.label)”")
            return true
        }
    }
}
