import DesignSystem
import Domain
import SwiftUI

/// "When was it given?"
struct GivenField: View {
    let model: AddModel
    /// Off when recording a dose, because then it was given.
    var allowsNotYet = true

    private var today: Day { model.app.today }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("When was it given?").font(.rowTitle).accessibilityAddTraits(.isHeader)
            ChipRows {
                chip("Today", isOn: isToday, .today(today))
                chip("Pick a date", isOn: isPicked, .picked(nil))
                if allowsNotYet { chip("Not given yet", isOn: model.state.dose.isNotYet, .notYet(due: nil)) }
            }
            if isPicked {
                DayWheel(day: model.state.dose.given, start: today, range: Day(1980, 1, 1)...today, zone: model.app.clock.timeZone()) { model.send(.when(.picked($0))) }
            }
            if let given = model.state.dose.given {
                Text(given.long).font(.detail).foregroundStyle(Color.textQuiet)
            } else if isPicked {
                Text("Turn the wheel to the date on the sticker.").font(.detail).foregroundStyle(Color.textQuiet)
            }
        }
    }

    private var isToday: Bool { if case .today = model.state.dose.when { true } else { false } }
    private var isPicked: Bool { if case .picked = model.state.dose.when { true } else { false } }

    private func chip(_ title: LocalizedStringKey, isOn: Bool, _ when: DoseDraft.When) -> some View {
        Button(title) { if !isOn { model.send(.when(when)) } }
            .buttonStyle(.chip(isOn: isOn))
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// "What next date did the vet write?"
struct NextField: View {
    let model: AddModel

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ChipRows {
                chip("3 weeks", isOn: model.state.dose.next == .threeWeeks, .threeWeeks)
                chip("1 month", isOn: model.state.dose.next == .oneMonth, .oneMonth)
                chip("1 year", isOn: model.state.dose.next == .oneYear, .oneYear)
                chip("Pick a date", isOn: isPicked, .picked(nil))
            }
            if isPicked {
                DayWheel(day: model.state.dose.nextDue, start: model.app.today, range: Day(1980, 1, 1)...Day(2100, 1, 1), zone: model.app.clock.timeZone()) { model.send(.next(.picked($0))) }
            }
            advice.font(.detail).foregroundStyle(Color.textQuiet)
        }
    }

    private var isPicked: Bool { if case .picked = model.state.dose.next { true } else { false } }

    private var advice: Text {
        if let given = model.state.dose.given, model.missing == .dose(.nextTooEarly) { return Text("This is not after the date given, \(given.long).") }
        if let next = model.state.dose.nextDue { return Text("\(next.long). Check it against the booklet.") }
        return isPicked ? Text("Turn the wheel to the date in the booklet.") : Text("No date in the booklet? Record it and add the date later.")
    }

    private func chip(_ title: LocalizedStringKey, isOn: Bool, _ next: DoseDraft.Next) -> some View {
        Button(title) { model.send(.next(isOn ? nil : next)) }
            .buttonStyle(.chip(isOn: isOn))
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// The phone's own date wheel. It always shows some date, so nothing counts until the owner moves it.
struct DayWheel: View {
    let day: Day?
    let start: Day
    let range: ClosedRange<Day>
    let zone: TimeZone
    let set: (Day) -> Void

    var body: some View {
        DatePicker("Date", selection: Binding { (day ?? start).date(in: zone) } set: { set(Day($0, in: zone)) },
                   in: range.lowerBound.date(hour: 0, in: zone)...range.upperBound.date(hour: 23, in: zone), displayedComponents: .date)
            .wheel()
            .background(Color.panel, in: .rect(cornerRadius: Radius.md))
    }
}
