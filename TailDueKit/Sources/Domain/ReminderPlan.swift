import Foundation

public struct ReminderSettings: Equatable, Codable, Sendable {
    /// Time to book a visit.
    public var leadDays = 14
    public var hour = 9
    public init() {}
}

public struct PlannedReminder: Equatable, Sendable {
    public enum Reason: Equatable, Sendable { case ahead(days: Int), tomorrow, today, overdue }
    public struct Line: Equatable, Sendable {
        public let pet: String
        public let item: TrackedItem
        public let due: Day
        public let reason: Reason

        public init(pet: String, item: TrackedItem, due: Day, reason: Reason) {
            (self.pet, self.item, self.due, self.reason) = (pet, item, due, reason)
        }
    }

    public let day: Day
    /// Empty on the very last one, which only asks the owner to open the app so new reminders can be set.
    public let lines: [Line]
    public var isLast: Bool { lines.isEmpty }
}

/// Which reminders should exist. The phone's limit is passed in, because Android has a different one.
public struct ReminderPlan: Equatable, Sendable {
    public let hour: Int
    public let reminders: [PlannedReminder]

    /// `earliest` is today, or tomorrow when today's hour has already passed.
    public init(_ list: DueList, earliest: Day, settings: ReminderSettings, limit: Int) {
        hour = settings.hour
        var lines: [Day: [PlannedReminder.Line]] = [:]
        for entry in list.entries {
            guard let due = entry.next else { continue }
            for (day, reason) in ReminderPlan.days(due: due, earliest: earliest, lead: settings.leadDays) {
                lines[day, default: []].append(.init(pet: entry.pet.name, item: entry.item, due: due, reason: reason))
            }
        }
        // One notification a day, however many pets it covers.
        let days = lines.keys.sorted()
        guard let final = days.last, limit > 0 else { reminders = []; return }
        let kept = days.prefix(limit - 1)
        let uncovered = days.count > kept.count ? days[kept.count] : final.adding(days: 7)
        reminders = kept.map { PlannedReminder(day: $0, lines: lines[$0]!) } + [PlannedReminder(day: uncovered, lines: [])]
    }

    private static func days(due: Day, earliest: Day, lead: Int) -> [(Day, PlannedReminder.Reason)] {
        var days: [(Day, PlannedReminder.Reason)] = [(due, .today)]
        if lead > 0 { days.append((due.adding(days: -1), .tomorrow)) }
        if lead > 1 { days.append((due.adding(days: -lead), .ahead(days: lead))) }
        // Weekly while overdue: the next four. The app sets new ones whenever it is opened.
        let late = max(0, due.days(until: earliest))
        let firstWeek = max(1, (late + 6) / 7)
        days += (firstWeek..<firstWeek + 4).map { (due.adding(days: 7 * $0), .overdue) }
        return days.filter { $0.0 >= earliest }
    }
}
