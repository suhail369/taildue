import DesignSystem
import Domain
import SwiftUI

/// Every dose of the visit with its next date. One is open at a time, and answering it opens the one below.
struct VisitDates: View {
    let model: VisitModel

    var body: some View {
        let doses = model.doses
        ForEach(model.pets) { pet in
            VStack(alignment: .leading, spacing: Space.s3) {
                Labelled(badge: PetFace(pet)) { Text(verbatim: pet.name).font(.rowTitle).accessibilityAddTraits(.isHeader) }
                ForEach(doses.filter { $0.id.pet == pet.id }) { given in
                    Divider()
                    DateRow(model: model, given: given, pet: pet).id(given.id)
                }
            }
            .card()
        }
    }
}

private struct DateRow: View {
    let model: VisitModel
    let given: VisitMachine.Given
    let pet: Pet

    private var isOpen: Bool { model.asking == given.id }
    private var dose: DoseDraft { VisitMachine.draft(of: given, in: model.state) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Button { withAnimation(.snappy) { model.ask(isOpen ? nil : given.id) } } label: {
                HStack(spacing: Space.s3) {
                    VStack(alignment: .leading, spacing: Space.s1) {
                        // The pet's own line is often out of view by now, and this date must not end up with another pet.
                        if isOpen { Text("\(given.id.treatment.title) for \(pet.name)").font(.rowTitle) } else {
                            Text(verbatim: given.id.treatment.title).font(.rowTitle)
                            answer
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down").font(.detail.weight(.semibold)).rotationEffect(.degrees(isOpen ? 180 : 0)).accessibilityHidden(true)
                }
                .frame(minHeight: Space.target)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint(isOpen ? Text("Closes the choices") : Text("Opens the choices for the next date"))
            if isOpen {
                // Before the dates, because choosing one closes this and opens the next.
                SmallPrintField(print: Binding { model.state.given.first { $0.id == given.id }?.smallPrint } set: { if let print = $0 { model.send(.smallPrint(print, given.id)) } })
                NextField(dose: dose, newest: VisitMachine.newest(given.id, model.app.records), pet: pet.name) { next in
                    // The page scrolls to a calendar that opens, and can do that only when it is there at once.
                    withAnimation(next == .picked(nil) ? nil : .snappy) { model.send(.next(next, given.id)) }
                }
            }
        }
    }

    @ViewBuilder private var answer: some View {
        given.smallPrint?.batchWords?.font(.detail).foregroundStyle(Color.textQuiet)
        if let next = dose.nextDue {
            Text("Next on \(next.long)").font(.detail).foregroundStyle(Color.textQuiet)
            switch model.check(given) {
            case .nextInPast: StatusTag(Text("Already passed"), icon: "exclamationmark.circle", tone: .overdue)
            case .nextTooEarly: StatusTag(Text("The next date is too early"), icon: "exclamationmark.circle", tone: .overdue)
            default: EmptyView()
            }
        } else {
            Text("No next date yet").font(.detail).foregroundStyle(Color.textQuiet)
        }
    }
}
