import Domain
import Features
import Services
import SwiftUI

/// The only place that knows which real parts the app is made of.
@main struct TailDueApp: App {
    private let app = AppModel(
        openStore: {
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
            return try SwiftDataStore.open(at: .applicationSupportDirectory.appending(path: "TailDue.store"))
        },
        drafts: FileDraftStore(folder: .applicationSupportDirectory),
        photos: FilePhotoStore(folder: .applicationSupportDirectory),
        reminders: PhoneReminders(),
        preferences: PhonePreferences(),
        clock: AppClock(now: { Date() }, timeZone: { .autoupdatingCurrent }, newID: { UUID() })
    )

    var body: some Scene {
        WindowGroup { RootView(app: app) }
    }
}
