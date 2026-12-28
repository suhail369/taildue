import Domain
import Features
import Services
import SwiftUI

/// The only place that knows which real parts the app is made of.
@main struct TailDueApp: App {
    private static let photos = FilePhotoStore(folder: .applicationSupportDirectory)
    private static let backups = PhoneBackups(photos: photos, home: .applicationSupportDirectory, temporary: .temporaryDirectory)
    private let app: AppModel

    init() {
        var now: @Sendable () -> Date = { Date() }
        #if SCREEN_TESTS
        ScreenTestStart.clear()
        now = ScreenTestStart.now
        #endif
        app = AppModel(
            openStore: {
                try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
                let store = try await SwiftDataStore.open(at: .applicationSupportDirectory.appending(path: "TailDue.store"))
                #if SCREEN_TESTS
                try await ScreenTestStart.fill(store, TailDueApp.backups)
                #endif
                return store
            },
            drafts: FileDraftStore(folder: .applicationSupportDirectory),
            photos: TailDueApp.photos,
            files: TemporaryFiles(temporary: .temporaryDirectory),
            backups: TailDueApp.backups,
            reminders: PhoneReminders(),
            preferences: PhonePreferences(),
            clock: AppClock(now: now, timeZone: { .autoupdatingCurrent }, newID: { UUID() })
        )
    }

    var body: some Scene {
        WindowGroup { RootView(app: app) }
    }
}
