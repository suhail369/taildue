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
            if isPicked {
                DayPicker(day: model.state.dose.nextDue, start: earliest, range: earliest...Day(2100, 1, 1), zone: model.app.clock.timeZone()) { model.send(.next(.picked($0))) }
                    .id(DayPicker.Place.next)
            }
            advice.font(.detail).foregroundStyle(Color.textQuiet)
            if DoseDraft.Next.quick.contains(where: hasPassed) {
                Text("Dates that have already passed cannot be chosen. If the next dose was missed, ask your vet for a new date.").font(.detail).foregroundStyle(Color.textQuiet)
            }
        }
    }

    private var earliest: Day { model.state.dose.earliestNext(today: today) }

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
                if let day = model.state.dose.given.flatMap(next.day) { Text(day.short).font(.caption) }
            }
        }
        .buttonStyle(.tile(isOn: isOn))
        // One that is already chosen can still be switched off again.
        .disabled(hasPassed(next) && !isOn)
        .accessibilityAddTraits(isOn ? .isSelected : [])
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
