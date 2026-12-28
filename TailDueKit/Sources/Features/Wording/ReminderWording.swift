import Domain
import Foundation

extension ReminderReply {
    static var titles: [Action: String] {
        [.given: String(spoken: "Record as given"), .booked: String(spoken: "Booked for…"), .inAWeek: String(spoken: "Remind me in a week"), .renewed: String(spoken: "Record renewal")]
    }
}

extension ReminderSettings {
    /// Such as "9:00" or "9:00 AM", as the phone writes it. Without a time zone, because on the night when clocks change one hour is missing.
    static func words(for hour: Int) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = .gmt
        return Day(2026, 1, 1).date(hour: hour, in: .gmt).spoken(style)
    }
}

extension PlannedReminder {
    /// The pet's picture stands beside a reminder about one pet. With several pets there is one picture too few, so each name gets its animal.
    func notice(hour: Int, picture: (Pet) -> Data?) -> Notice {
        if isLast {
            return Notice(day: day, hour: hour, title: String(spoken: "Open TailDue to keep reminders running"), body: String(spoken: "The phone holds only so many reminders. Opening the app sets the next ones."))
        }
        let pets = lines.map(\.pet).reduce(into: [Pet]()) { if !$0.contains($1) { $0.append($1) } }, items = lines.map(\.item.id)
        if lines.count == 1 {
            return Notice(day: day, hour: hour, title: lines[0].text(for: pets[0].name), body: lines[0].advice, picture: picture(pets[0]), items: items, buttons: buttons)
        }
        if pets.count == 1 {
            return Notice(day: day, hour: hour, title: pets[0].name, body: lines.map { $0.text(for: pets[0].name) }.joined(separator: "\n"), picture: picture(pets[0]), items: items, buttons: buttons)
        }
        let names = pets.map(\.label)
        let title = names.count > 3 ? String(spoken: "\(names.prefix(3).joined(separator: ", ")) and \(names.count - 3) more") : names.spoken
        return Notice(day: day, hour: hour, title: title, body: lines.map { $0.text(for: $0.pet.label) }.joined(separator: "\n"), items: items, buttons: buttons)
    }
}

extension PlannedReminder.Line {
    func text(for pet: String) -> String {
        if item.isLicence { return licenceText(for: pet) }
        return switch reason {
        case .ahead(let days): String(spoken: "\(pet): \(item.title) due in \(days) days")
        case .tomorrow: String(spoken: "\(pet): \(item.title) due tomorrow")
        case .today: String(spoken: "\(pet): \(item.title) due today")
        case .overdue: String(spoken: "\(pet): \(item.title) is overdue")
        case .visitTomorrow: String(spoken: "\(pet): \(item.title) is booked for tomorrow")
        case .visitToday: String(spoken: "\(pet): \(item.title) is booked for today")
        case .unanswered(let day): String(spoken: "\(pet): Was \(item.title) given on \(day.visit)?")
        case .noDate: String(spoken: "\(pet): \(item.title) has no next date")
        }
    }

    /// Only on a reminder about one thing. There is always a date to say, except for something without one.
    var advice: String {
        if item.isLicence { return licenceAdvice }
        return switch reason {
        case .ahead: String(spoken: "Time to book the vet.")
        case .visitTomorrow, .visitToday: String(spoken: "Take the paper booklet with you.")
        case .unanswered: String(spoken: "Record it, or book another day.")
        case .noDate: String(spoken: "Ask your vet when the next one is due.")
        case .tomorrow, .today: due.map { String(spoken: "Due on \($0.long).") } ?? ""
        case .overdue: due.map { String(spoken: "It was due on \($0.long).") } ?? ""
        }
    }
}
