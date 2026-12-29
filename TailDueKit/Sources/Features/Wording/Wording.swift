import DesignSystem
import Domain
import SwiftUI

/// Turns rules into words. Text is looked up in the app's String Catalog.
extension Day {
    /// Such as "28 December 2027", in the order the owner's phone uses.
    var long: String { date(in: .gmt).spoken(Day.style(.long)) }
    var short: String { date(in: .gmt).spoken(Day.style(.abbreviated)) }

    /// With the day of the week, as people talk about a visit: "Mon 4 Jan". A visit is never far away, so the year is left out.
    var visit: String {
        date(in: .gmt).spoken(Day.gmt(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
    }

    /// "4 October" this year, and "4 October 2025" in any other.
    func long(from today: Day) -> String { year == today.year ? date(in: .gmt).spoken(Day.gmt(.dateTime.day().month(.wide))) : long }

    /// Below a graph.
    var dayOnly: String { date(in: .gmt).spoken(Day.gmt(.dateTime.day().month(.abbreviated))) }
    var monthOnly: String { date(in: .gmt).spoken(Day.gmt(.dateTime.month(.abbreviated))) }
    /// In the owner's own digits.
    var dayNumber: String { date(in: .gmt).spoken(Day.gmt(.dateTime.day())) }
    var wholeMonth: String { date(in: .gmt).spoken(Day.gmt(.dateTime.month(.wide))) }
    var monthAndYear: String { date(in: .gmt).spoken(Day.gmt(.dateTime.month(.wide).year())) }
    var yearOnly: String { date(in: .gmt).spoken(Day.gmt(.dateTime.year())) }

    private static func gmt(_ style: Date.FormatStyle) -> Date.FormatStyle {
        var style = style
        style.timeZone = .gmt
        return style
    }

    private static func style(_ length: Date.FormatStyle.DateStyle) -> Date.FormatStyle { gmt(Date.FormatStyle(date: length, time: .omitted)) }
}

/// Nil for what was not typed, so a screen shows nothing in its place.
extension SmallPrint {
    var productText: Text? { tidy.product.isEmpty ? nil : Text(verbatim: tidy.product) }
    /// Below the word "Batch".
    var batchText: Text? { tidy.batch.isEmpty ? nil : Text(verbatim: tidy.batch) }
    var onSticker: StickerText { batchText.map { .filled($0) } ?? .none }
    var batchWords: Text? { tidy.batch.isEmpty ? nil : Text("Batch \(tidy.batch)") }
}

extension TrackedItem {
    var title: String { treatment.title }
    var symbol: String { treatment.symbol }
}

extension Treatment {
    var title: String {
        switch kind {
        case .vaccine: name
        case .deworming: String(spoken: "Deworming")
        case .tickAndFlea: String(spoken: "Tick and flea")
        case .licence: String(spoken: "City licence")
        }
    }

    var symbol: String {
        switch kind {
        case .vaccine: "syringe.fill"
        case .deworming: "pills.fill"
        case .tickAndFlea: "ladybug.fill"
        case .licence: "building.columns.fill"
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
        case .booked(_, 0): StatusTag(Text("Booked for today"), icon: "calendar.badge.checkmark", tone: .booked)
        case .booked(let day, _): StatusTag(Text("Booked for \(day.visit)"), icon: "calendar.badge.checkmark", tone: .booked)
        }
    }
}

extension DueEntry {
    /// The same as its tag, where the name of the item is not written beside it.
    var tagWithTitle: StatusTag {
        let title = item.title
        return switch state {
        case _ where item.isLicence: licenceTagWithTitle
        case .noDate: StatusTag(Text("\(title) has no next date"), icon: "questionmark.circle", tone: .plain)
        case .later: laterWithTitle
        case .soon(1): StatusTag(Text("\(title) due in 1 day"), icon: "clock", tone: .soon)
        case .soon(let days): StatusTag(Text("\(title) due in \(days) days"), icon: "clock", tone: .soon)
        case .today: StatusTag(Text("\(title) due today"), icon: "clock", tone: .soon)
        case .overdue(1): StatusTag(Text("\(title) overdue by 1 day"), icon: "exclamationmark.circle", tone: .overdue)
        case .overdue(let days): StatusTag(Text("\(title) overdue by \(days) days"), icon: "exclamationmark.circle", tone: .overdue)
        case .booked(_, 0): StatusTag(Text("\(title) booked for today"), icon: "calendar.badge.checkmark", tone: .booked)
        case .booked(let day, _): StatusTag(Text("\(title) booked for \(day.visit)"), icon: "calendar.badge.checkmark", tone: .booked)
        }
    }

    var laterWithTitle: StatusTag { StatusTag(next.map { Text("\(item.title), \($0.short)") } ?? Text(verbatim: item.title), icon: "calendar", tone: .plain) }
}
