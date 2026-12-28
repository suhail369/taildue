import Domain
import Features
import Services
import SwiftUI

/// The only place that knows which real parts the app is made of.
@main struct TailDueApp: App {
    private static let photos = FilePhotoStore(folder: .applicationSupportDirectory)
    private let app = AppModel(
        openStore: {
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
            return try await SwiftDataStore.open(at: .applicationSupportDirectory.appending(path: "TailDue.store"))
        },
        drafts: FileDraftStore(folder: .applicationSupportDirectory),
        photos: TailDueApp.photos,
        files: TemporaryFiles(temporary: .temporaryDirectory),
        backups: PhoneBackups(photos: photos, home: .applicationSupportDirectory, temporary: .temporaryDirectory),
        reminders: PhoneReminders(),
        preferences: PhonePreferences(),
        clock: AppClock(now: { Date() }, timeZone: { .autoupdatingCurrent }, newID: { UUID() })
    )

    var body: some Scene {
        WindowGroup { RootView(app: app) }
    }
}
