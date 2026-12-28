import XCTest

final class RestoreTests: ScreenTest {
    /// With very large text, a page can be made again while it works. In another app that once left the Restore button dead.
    func testRestoringWithTheLargestText() {
        open(.restored, with: Self.largestText)
        see("Kaju")
        restoreWhatWasReplaced()
        see("Moti")
        dontSee("Kaju")

        // What was replaced just now is kept in turn, also after closing the app.
        open(nil, with: Self.largestText)
        see("Moti")
        restoreWhatWasReplaced()
        see("Kaju")
        dontSee("Moti")
    }

    private func restoreWhatWasReplaced() {
        app.tabBars.buttons["Settings"].tap()
        tap("Backup")
        tap("Undo the last restore")
        see("Before the last restore")
        tap("Replace with this backup")
        see("Your records are back")
        tap("Done")
        app.tabBars.buttons["Due"].tap()
    }
}
