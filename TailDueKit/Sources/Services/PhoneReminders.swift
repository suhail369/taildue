import Domain
import Foundation
@preconcurrency import UserNotifications

/// Reminders are local notifications. Nothing is sent from a server.
public final class PhoneReminders: NSObject, ReminderCenter {
    /// iOS keeps the 64 nearest and drops the rest without saying so.
    public let limit = 64
    private static let itemsKey = "items"
    @MainActor private var answer: (@MainActor @Sendable (ReminderReply) async -> Void)?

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
            if !notice.items.isEmpty {
                content.categoryIdentifier = notice.buttons.rawValue
                content.userInfo = [PhoneReminders.itemsKey: notice.items.map(\.uuidString)]
            }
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

    // MARK: Buttons

    @MainActor public func name(buttons titles: [ReminderReply.Action: String]) {
        let sets = ReminderReply.Buttons.allCases.map { set in
            // Only "Remind me in a week" needs no screen. The others open the app, because the owner has to check or choose something.
            let buttons = set.actions.compactMap { action in titles[action].map { UNNotificationAction(identifier: action.rawValue, title: $0, options: action == .inAWeek ? [] : [.foreground]) } }
            return UNNotificationCategory(identifier: set.rawValue, actions: buttons, intentIdentifiers: [])
        }
        UNUserNotificationCenter.current().setNotificationCategories(Set(sets))
    }

    @MainActor public func listen(answer: @escaping @MainActor @Sendable (ReminderReply) async -> Void) {
        self.answer = answer
        UNUserNotificationCenter.current().delegate = self
    }
}

extension PhoneReminders: UNUserNotificationCenterDelegate {
    /// iOS keeps an app awake that it woke only for this tap until `done` is called, which has to happen on the main thread.
    public func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler done: @escaping () -> Void) {
        nonisolated(unsafe) let done = done
        let action = response.actionIdentifier == UNNotificationDefaultActionIdentifier ? .open : ReminderReply.Action(rawValue: response.actionIdentifier)
        let items = (response.notification.request.content.userInfo[PhoneReminders.itemsKey] as? [String] ?? []).compactMap(UUID.init(uuidString:))
        Task { @MainActor in
            if let action { await answer?(ReminderReply(action, about: items)) }
            done()
        }
    }

    /// The due list already shows it, but the owner may be on another screen.
    public func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .sound, .list])
    }
}
