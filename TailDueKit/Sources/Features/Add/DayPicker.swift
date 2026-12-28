import DesignSystem
import Domain
import SwiftUI

/// Chooses one whole day.
struct DayPicker: View {
    /// Where a calendar can open, so the page can scroll to it.
    enum Place: Hashable { case given, next }

    let day: Day?
    /// The month to open when nothing is chosen yet.
    let start: Day
    let range: ClosedRange<Day>
    let zone: TimeZone
    let choose: (Day) -> Void

    var body: some View {
        MonthCalendar(chosen: day.map(parts), range: range.lowerBound.date(hour: 0, in: zone)...range.upperBound.date(hour: 23, in: zone), start: parts(start), calendar: calendar) { parts in
            if let year = parts.year, let month = parts.month, let day = parts.day { choose(Day(year, month, day)) }
        }
        .padding(.horizontal, Space.s2)
        .background(Color.panel, in: .rect(cornerRadius: Radius.md))
    }

    /// Always the calendar of the booklet, also on a phone set to another one, but with the week starting on the owner's first day.
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        calendar.locale = .autoupdatingCurrent
        calendar.firstWeekday = Calendar.autoupdatingCurrent.firstWeekday
        return calendar
    }

    private func parts(_ day: Day) -> DateComponents { DateComponents(calendar: calendar, year: day.year, month: day.month, day: day.day) }
}
