import DesignSystem
import Domain
import SwiftUI

/// A licence runs out. It is not due, not overdue and not given, so it has words of its own.
extension DueEntry {
    var tag: StatusTag { item.isLicence ? state.licenceTag : state.tag }

    /// The same, where "City licence" is not written beside it.
    var licenceTagWithTitle: StatusTag {
        let title = item.title
        return switch state {
        case .soon(1): StatusTag(Text("\(title) runs out in 1 day"), icon: "clock", tone: .soon)
        case .soon(let days): StatusTag(Text("\(title) runs out in \(days) days"), icon: "clock", tone: .soon)
        case .today: StatusTag(Text("\(title) runs out today"), icon: "clock", tone: .soon)
        case .overdue(1): StatusTag(Text("\(title) ran out 1 day ago"), icon: "exclamationmark.circle", tone: .overdue)
        case .overdue(let days): StatusTag(Text("\(title) ran out \(days) days ago"), icon: "exclamationmark.circle", tone: .overdue)
        case .later, .noDate, .booked: laterWithTitle
        }
    }

    /// Whose it is, and which date it is about.
    var about: Text {
        guard let next else { return Text(verbatim: pet.name) }
        guard item.isLicence else { return Text("\(pet.name), due \(next.long)") }
        return if case .overdue = state { Text("\(pet.name), ran out \(next.long)") } else { Text("\(pet.name), runs out \(next.long)") }
    }
}

private extension DueState {
    var licenceTag: StatusTag {
        switch self {
        case .soon(1): StatusTag(Text("Runs out in 1 day"), icon: "clock", tone: .soon)
        case .soon(let days): StatusTag(Text("Runs out in \(days) days"), icon: "clock", tone: .soon)
        case .today: StatusTag(Text("Runs out today"), icon: "clock", tone: .soon)
        case .overdue(1): StatusTag(Text("Ran out 1 day ago"), icon: "exclamationmark.circle", tone: .overdue)
        case .overdue(let days): StatusTag(Text("Ran out \(days) days ago"), icon: "exclamationmark.circle", tone: .overdue)
        case .later: tag
        // The form asks for a date and no visit is ever booked, so only a file made by hand gets here.
        case .noDate, .booked: StatusTag(Text("Not entered"), icon: "questionmark.circle", tone: .plain)
        }
    }
}

extension PlannedReminder.Line {
    func licenceText(for pet: String) -> String {
        switch reason {
        case .ahead(let days): String(spoken: "\(pet): \(item.title) runs out in \(days) days")
        case .tomorrow: String(spoken: "\(pet): \(item.title) runs out tomorrow")
        case .today: String(spoken: "\(pet): \(item.title) runs out today")
        default: String(spoken: "\(pet): \(item.title) has run out")
        }
    }

    /// What has to be done for it is up to the city, so the app only says when.
    var licenceAdvice: String {
        guard let due else { return "" }
        return switch reason {
        case .ahead: String(spoken: "Time to renew it. It runs out on \(due.long).")
        case .tomorrow, .today: String(spoken: "It runs out on \(due.long).")
        default: String(spoken: "It ran out on \(due.long).")
        }
    }
}
