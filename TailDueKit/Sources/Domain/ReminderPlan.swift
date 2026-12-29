import Foundation

public struct PlannedReminder: Equatable, Sendable {
    public enum Reason: Equatable, Sendable {
        case ahead(days: Int), tomorrow, today, overdue
        case visitTomorrow, visitToday
        /// The visit was on this day and nothing is recorded.
        case unanswered(Day)
        /// Only when the owner asked for a reminder about something without a date.
        case noDate
    }
    public struct Line: Equatable, Sendable {
        public let pet: Pet
        public let item: TrackedItem
        public let due: Day?
        public let reason: Reason

        public init(pet: Pet, item: TrackedItem, due: Day?, reason: Reason) {
            (self.pet, self.item, self.due, self.reason) = (pet, item, due, reason)
        }
    }

    public let day: Day
    /// Empty on the very last one, which only asks the owner to open the app so new reminders can be set.
    public let lines: [Line]
    public var isLast: Bool { lines.isEmpty }
    /// With a vaccine on it too, the buttons are about that. The licence can still be opened by tapping the reminder.
    public var buttons: ReminderReply.Buttons { !isLast && lines.allSatisfy(\.item.isLicence) ? .licence : .dose }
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
            for (day, reason) in ReminderPlan.days(of: entry, earliest: earliest, settings) {
                lines[day, default: []].append(.init(pet: entry.pet, item: entry.item, due: entry.next, reason: reason))
            }
        }
        // One notification a day, however many pets it covers.
        let days = lines.keys.sorted()
        guard let final = days.last, limit > 0 else { reminders = []; return }
        let kept = days.prefix(limit - 1)
        let uncovered = days.count > kept.count ? days[kept.count] : final.adding(days: 7)
        reminders = kept.map { PlannedReminder(day: $0, lines: lines[$0]!) } + [PlannedReminder(day: uncovered, lines: [])]
    }

    /// The day before a visit and its morning, without what has already passed. The screen promises exactly these.
    public static func days(ofVisit booked: Day, earliest: Day) -> [Day] {
        [booked.adding(days: -1), booked].filter { $0 >= earliest }
    }

    /// A booked visit replaces every reminder up to its day. "Remind me later" keeps the phone quiet until that day,
    /// except on the morning of a booked visit, because nobody means to miss that by asking for a reminder later.
    private static func days(of entry: DueEntry, earliest: Day, _ settings: ReminderSettings) -> [(Day, PlannedReminder.Reason)] {
        let due = entry.next, booked = entry.plan?.booked
        let again = entry.plan?.again.flatMap { day in booked.map { day <= $0 } == true ? nil : day }
        var days = Set([again].compactMap(\.self))
        if let booked { days.formUnion(ReminderPlan.days(ofVisit: booked, earliest: earliest)) }
        if let due {
            let usual = [settings.first(for: due), due.adding(days: -1), due]
            days.formUnion(usual.filter { day in booked.map { day > $0 } ?? true })
        }
        // Weekly while nothing is recorded: the next four. The app sets new ones whenever it is opened.
        if let last = [due, booked].compactMap(\.self).max() {
            let start = max(last, again ?? last), late = max(0, start.days(until: earliest)), firstWeek = max(1, (late + 6) / 7)
            days.formUnion((firstWeek..<firstWeek + 4).map { start.adding(days: 7 * $0) })
        }
        return days.filter { $0 >= earliest && ($0 >= again ?? earliest || $0 == booked) }.sorted().map { ($0, reason(on: $0, due: due, booked: booked)) }
    }

    private static func reason(on day: Day, due: Day?, booked: Day?) -> PlannedReminder.Reason {
        if let booked, day <= booked { return day == booked ? .visitToday : .visitTomorrow }
        switch due.map({ day.days(until: $0) }) {
        case 0?: return .today
        case 1?: return .tomorrow
        case let days? where days > 1: return .ahead(days: days)
        case nil where booked == nil: return .noDate
        default: return booked.map { .unanswered($0) } ?? .overdue
        }
    }
}
