import Domain
import Foundation
@preconcurrency import UserNotifications

/// Reminders are local notifications. Nothing is sent from a server.
public struct PhoneReminders: ReminderCenter {
    /// iOS keeps the 64 nearest and drops the rest without saying so.
    public let limit = 64

    public init() {}

    public func permission() async -> ReminderPermission {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: .notAsked
        case .denied: .off
        default: .on
        }
    }

    public func ask() async -> ReminderPermission {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        return await permission()
    }

    public func replaceAll(with notices: [Notice]) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for notice in notices {
            let content = UNMutableNotificationContent()
            content.title = notice.title
            content.body = notice.body
            content.sound = .default
            if let picture = notice.picture, let attachment = attachment(picture) { content.attachments = [attachment] }
            // No time zone, so it is 9:00 wherever the owner is. The calendar is named, because a phone can be set to another one.
            let time = DateComponents(calendar: Calendar(identifier: .gregorian), year: notice.day.year, month: notice.day.month, day: notice.day.day, hour: notice.hour)
            try? await center.add(UNNotificationRequest(identifier: notice.day.iso, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: time, repeats: false)))
        }
    }

    /// iOS moves the file away, so every reminder needs its own.
    private func attachment(_ picture: Data) -> UNNotificationAttachment? {
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".png")
        guard (try? picture.write(to: file)) != nil else { return nil }
        return try? UNNotificationAttachment(identifier: "", url: file)
    }
}
