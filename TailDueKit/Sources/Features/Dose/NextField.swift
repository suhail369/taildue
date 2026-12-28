import DesignSystem
import Domain
import SwiftUI

/// "What next date did the vet write?" Every choice shows the date it leads to, so it can be compared with the booklet.
struct NextField: View {
    let dose: DoseDraft
    /// The day of the newest dose already recorded of the same item.
    let newest: Day?
    let pet: String
    let choose: (DoseDraft.Next?) -> Void
    @Environment(AppModel.self) private var app

    private var today: Day { app.today }
    private var missing: DoseDraft.Missing? { dose.missingNext(today: today, newest: newest) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            TileGrid(narrowest: 100) {
                ForEach(DoseDraft.Next.quick, id: \.self) { tile($0) }
                Button { choose(isPicked ? nil : .picked(nil)) } label: {
                    VStack(spacing: 2) {
                        Text("Pick a date")
                        Image(systemName: "calendar").accessibilityHidden(true)
                    }
                }
                .buttonStyle(.tile(isOn: isPicked))
                .accessibilityAddTraits(isPicked ? .isSelected : [])
            }
            if DoseDraft.Next.quick.contains(where: hasPassed) {
                Label("Dates with this sign have already passed.", systemImage: Self.passedSymbol).font(.detail).foregroundStyle(Color.textQuiet)
            }
            if isPicked {
                NextDayPicker(dose: dose, newest: newest) { choose(.picked($0)) }.id(DayPicker.Place.next)
            }
            if missing == .nextInPast, let next = dose.nextDue { PassedNote(next: next, pet: pet) } else { advice.font(.detail).foregroundStyle(Color.textQuiet) }
        }
    }

    private static let passedSymbol = "exclamationmark.circle"

    private var isPicked: Bool { if case .picked = dose.next { true } else { false } }

    private var advice: Text {
        if let next = dose.nextDue, missing == nil { return Text("\(next.long). Check it against the booklet.") }
        return isPicked ? Text("Tap the next date in the booklet.") : Text("No date in the booklet? Record it and add the date later.")
    }

    private func hasPassed(_ next: DoseDraft.Next) -> Bool {
        dose.given.flatMap(next.day).map { $0 < today } ?? false
    }

    private func tile(_ next: DoseDraft.Next) -> some View {
        let isOn = dose.next == next
        return Button { choose(isOn ? nil : next) } label: {
            VStack(spacing: 2) {
                name(of: next)
                if let day = dose.given.flatMap(next.day) {
                    HStack(spacing: 3) {
                        if hasPassed(next) { Image(systemName: Self.passedSymbol).accessibilityHidden(true) }
                        Text(day.short)
                    }
                    .font(.caption)
                }
            }
        }
        .buttonStyle(.tile(isOn: isOn, isQuiet: hasPassed(next)))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityValue(hasPassed(next) ? Text("Already passed") : Text(verbatim: ""))
    }

    private func name(of next: DoseDraft.Next) -> Text {
        switch next {
        case .twoWeeks: Text("2 weeks")
        case .threeWeeks: Text("3 weeks")
        case .oneMonth: Text("1 month")
        case .twoMonths: Text("2 months")
        case .threeMonths: Text("3 months")
        case .sixMonths: Text("6 months")
        case .oneYear: Text("1 year")
        case .threeYears: Text("3 years")
        case .picked: Text("Pick a date")
        }
    }
}

/// The calendar for a next date. A day that has passed can be chosen, because the dose may have been missed.
struct NextDayPicker: View {
    let dose: DoseDraft
    let newest: Day?
    let choose: (Day) -> Void
    @Environment(AppModel.self) private var app

    var body: some View {
        let first = dose.earliestNext(newest: newest)
        DayPicker(day: dose.nextDue, start: max(first ?? app.today, app.today), range: (first ?? Day(1980, 1, 1))...Day(2100, 1, 1), zone: app.clock.timeZone(), choose: choose)
    }
}

/// Says at once what a passed date leads to. Saving then asks again.
struct PassedNote: View {
    /// So the page can scroll to it.
    static let place = "passed"
    let next: Day
    let pet: String

    var body: some View {
        WarningNote(Text("\(next.long) has already passed. \(pet) will be shown as overdue until a newer dose is recorded.")).id(Self.place)
    }
}
