import DesignSystem
import Domain
import SwiftUI

/// "What next date did the vet write?" Every choice shows the date it leads to, so it can be compared with the booklet.
struct NextField: View {
    let model: AddModel

    private var today: Day { model.app.today }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            TileGrid(narrowest: 100) {
                ForEach(DoseDraft.Next.quick, id: \.self) { tile($0) }
                Button { model.send(.next(isPicked ? nil : .picked(nil))) } label: {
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
                NextDayPicker(model: model, day: model.state.dose.nextDue) { model.send(.next(.picked($0))) }.id(DayPicker.Place.next)
            }
            if model.isMissed { PassedNote(model: model) } else { advice.font(.detail).foregroundStyle(Color.textQuiet) }
        }
    }

    private static let passedSymbol = "exclamationmark.circle"

    private var isPicked: Bool { if case .picked = model.state.dose.next { true } else { false } }

    private var advice: Text {
        if let next = model.state.dose.nextDue, model.missing == nil { return Text("\(next.long). Check it against the booklet.") }
        return isPicked ? Text("Tap the next date in the booklet.") : Text("No date in the booklet? Record it and add the date later.")
    }

    private func hasPassed(_ next: DoseDraft.Next) -> Bool {
        model.state.dose.given.flatMap(next.day).map { $0 < today } ?? false
    }

    private func tile(_ next: DoseDraft.Next) -> some View {
        let isOn = model.state.dose.next == next
        return Button { model.send(.next(isOn ? nil : next)) } label: {
            VStack(spacing: 2) {
                name(of: next)
                if let day = model.state.dose.given.flatMap(next.day) {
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
    let model: AddModel
    let day: Day?
    let choose: (Day) -> Void

    var body: some View {
        let first = model.state.dose.earliestNext(newest: model.newest)
        DayPicker(day: day, start: max(first ?? model.app.today, model.app.today), range: (first ?? Day(1980, 1, 1))...Day(2100, 1, 1), zone: model.app.clock.timeZone(), choose: choose)
    }
}

/// Says at once what a passed date leads to. Saving then asks again.
struct PassedNote: View {
    /// So the page can scroll to it.
    static let place = "passed"
    let model: AddModel

    var body: some View {
        if let next = model.state.dose.nextDue {
            WarningNote(Text("\(next.long) has already passed. \(model.state.name) will be shown as overdue until a newer dose is recorded.")).id(Self.place)
        }
    }
}
