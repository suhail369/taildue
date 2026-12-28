import DesignSystem
import Domain
import SwiftUI

/// Turns rules into words. Text is looked up in the app's String Catalog.
extension Day {
    /// Such as "28 December 2027", in the order the owner's phone uses.
    var long: String { date(in: .gmt).formatted(Day.style(.long)) }
    var short: String { date(in: .gmt).formatted(Day.style(.abbreviated)) }

    private static func style(_ length: Date.FormatStyle.DateStyle) -> Date.FormatStyle {
        var style = Date.FormatStyle(date: length, time: .omitted)
        style.timeZone = .gmt
        return style
    }
}

extension TrackedItem {
    var title: String {
        switch kind {
        case .vaccine: name
        case .deworming: String(localized: "Deworming")
        case .tickAndFlea: String(localized: "Tick and flea")
        }
    }
}

extension DueState {
    var tag: StatusTag {
        switch self {
        case .noDate: StatusTag(Text("No next date. Ask your vet"), icon: "questionmark.circle", tone: .plain)
        case .later: StatusTag(Text("Later"), icon: "calendar", tone: .plain)
        case .soon(1): StatusTag(Text("Due in 1 day"), icon: "clock", tone: .soon)
        case .soon(let days): StatusTag(Text("Due in \(days) days"), icon: "clock", tone: .soon)
        case .today: StatusTag(Text("Due today"), icon: "clock", tone: .soon)
        case .overdue(1): StatusTag(Text("Overdue by 1 day"), icon: "exclamationmark.circle", tone: .overdue)
        case .overdue(let days): StatusTag(Text("Overdue by \(days) days"), icon: "exclamationmark.circle", tone: .overdue)
        }
    }
}

extension Pet.Tint {
    var color: Color {
        switch self {
        case .sky: .petSky
        case .lilac: .petLilac
        case .rose: .petRose
        case .sand: .petSand
        case .slate: .petSlate
        }
    }

    var name: Text {
        switch self {
        case .sky: Text("Blue")
        case .lilac: Text("Purple")
        case .rose: Text("Pink")
        case .sand: Text("Sand")
        case .slate: Text("Grey")
        }
    }
}

extension Pet.Kind {
    var name: LocalizedStringKey {
        switch self {
        case .dog: "Dog"
        case .cat: "Cat"
        case .other: "Other"
        }
    }
}

extension PlannedReminder {
    func notice(hour: Int) -> Notice {
        if isLast {
            return Notice(day: day, hour: hour, title: String(localized: "Open TailDue to keep reminders running"), body: String(localized: "The phone holds only so many reminders. Opening the app sets the next ones."))
        }
        if lines.count == 1 {
            return Notice(day: day, hour: hour, title: lines[0].text, body: lines[0].advice)
        }
        let pets = lines.map(\.pet).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        let title = pets.count > 3 ? String(localized: "\(pets.prefix(3).joined(separator: ", ")) and \(pets.count - 3) more") : pets.formatted(.list(type: .and))
        return Notice(day: day, hour: hour, title: title, body: lines.map(\.text).joined(separator: "\n"))
    }
}

extension PlannedReminder.Line {
    var text: String {
        switch reason {
        case .ahead(let days): String(localized: "\(pet): \(item.title) due in \(days) days")
        case .tomorrow: String(localized: "\(pet): \(item.title) due tomorrow")
        case .today: String(localized: "\(pet): \(item.title) due today")
        case .overdue: String(localized: "\(pet): \(item.title) is overdue")
        }
    }

    var advice: String {
        switch reason {
        case .ahead: String(localized: "Time to book the vet.")
        case .tomorrow, .today: String(localized: "Due on \(due.long).")
        case .overdue: String(localized: "It was due on \(due.long).")
        }
    }
}
