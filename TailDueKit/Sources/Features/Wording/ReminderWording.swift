import Domain
import Foundation

extension ReminderReply {
    static var titles: [Action: String] {
        [.given: String(localized: "Record as given"), .booked: String(localized: "Booked for…"), .inAWeek: String(localized: "Remind me in a week")]
    }
}

extension ReminderSettings {
    /// Such as "9:00" or "9:00 AM", as the phone writes it. Without a time zone, because on the night when clocks change one hour is missing.
    static func words(for hour: Int) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = .gmt
        return Day(2026, 1, 1).date(hour: hour, in: .gmt).formatted(style)
    }
}

extension PlannedReminder {
    /// The pet's picture stands beside a reminder about one pet. With several pets there is one picture too few, so each name gets its animal.
    func notice(hour: Int, picture: (Pet) -> Data?) -> Notice {
        if isLast {
            return Notice(day: day, hour: hour, title: String(localized: "Open TailDue to keep reminders running"), body: String(localized: "The phone holds only so many reminders. Opening the app sets the next ones."))
        }
        let pets = lines.map(\.pet).reduce(into: [Pet]()) { if !$0.contains($1) { $0.append($1) } }, items = lines.map(\.item.id)
        if lines.count == 1 {
            return Notice(day: day, hour: hour, title: lines[0].text(for: pets[0].name), body: lines[0].advice, picture: picture(pets[0]), items: items)
        }
        if pets.count == 1 {
            return Notice(day: day, hour: hour, title: pets[0].name, body: lines.map { $0.text(for: pets[0].name) }.joined(separator: "\n"), picture: picture(pets[0]), items: items)
        }
        let names = pets.map(\.label)
        let title = names.count > 3 ? String(localized: "\(names.prefix(3).joined(separator: ", ")) and \(names.count - 3) more") : names.formatted(.list(type: .and))
        return Notice(day: day, hour: hour, title: title, body: lines.map { $0.text(for: $0.pet.label) }.joined(separator: "\n"), items: items)
    }
}

extension PlannedReminder.Line {
    func text(for pet: String) -> String {
        switch reason {
        case .ahead(let days): String(localized: "\(pet): \(item.title) due in \(days) days")
        case .tomorrow: String(localized: "\(pet): \(item.title) due tomorrow")
        case .today: String(localized: "\(pet): \(item.title) due today")
        case .overdue: String(localized: "\(pet): \(item.title) is overdue")
        case .visitTomorrow: String(localized: "\(pet): \(item.title) is booked for tomorrow")
        case .visitToday: String(localized: "\(pet): \(item.title) is booked for today")
        case .unanswered(let day): String(localized: "\(pet): Was \(item.title) given on \(day.visit)?")
        case .noDate: String(localized: "\(pet): \(item.title) has no next date")
        }
    }

    /// Only on a reminder about one thing. There is always a date to say, except for something without one.
    var advice: String {
        switch reason {
        case .ahead: String(localized: "Time to book the vet.")
        case .visitTomorrow, .visitToday: String(localized: "Take the paper booklet with you.")
        case .unanswered: String(localized: "Record it, or book another day.")
        case .noDate: String(localized: "Ask your vet when the next one is due.")
        case .tomorrow, .today: due.map { String(localized: "Due on \($0.long).") } ?? ""
        case .overdue: due.map { String(localized: "It was due on \($0.long).") } ?? ""
        }
    }
}
