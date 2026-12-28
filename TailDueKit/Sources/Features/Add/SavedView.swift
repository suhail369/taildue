import DesignSystem
import Domain
import SwiftUI

/// The stamp lands only after the phone has stored the dose. Then, once, the app offers reminders.
struct SavedView: View {
    let model: AddModel
    @State private var isAsking = false

    private var app: AppModel { model.app }

    var body: some View {
        if let saved = model.state.saved {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    if let given = saved.given {
                        DoseSticker(title: Text(verbatim: saved.item.title), corner: Text(verbatim: model.state.name), color: model.state.tint.color,
                                    nextDue: saved.next.map { Text($0.short) } ?? Text("Not entered"), stamp: Text(given.short), lands: true)
                    } else if let next = saved.next {
                        DoseStep(.next, title: Text(next.long), detail: Text("\(saved.item.title) for \(model.state.name), not given yet"))
                    }
                    if offers(saved), let next = saved.next { offer(saved, next: next) } else { summary(saved) }
                }
                .page()
            }
            .toolbar { ToolbarItem(placement: .primaryAction) { Button("Undo") { model.send(.undo) }.disabled(model.isSaving) } }
            .bottomBar {
                if model.state.work == .failed { Text("Could not undo. Try again.").font(.detail).foregroundStyle(Color.overdue) }
                if offers(saved) {
                    Button("Turn on reminders") { answer(turnOn: true) }.buttonStyle(.wide()).disabled(isAsking)
                    Button("Not now") { answer(turnOn: false) }.buttonStyle(.wide(.quiet)).disabled(isAsking)
                } else {
                    Button("See the due list") { model.close() }.buttonStyle(.wide())
                }
            }
        }
    }

    private func offers(_ saved: AddMachine.Saved) -> Bool { saved.next != nil && (app.shouldOfferReminders || isAsking) }

    private func answer(turnOn: Bool) {
        isAsking = true
        Task {
            await app.answerOffer(turnOn: turnOn)
            model.close()
        }
    }

    @ViewBuilder private func summary(_ saved: AddMachine.Saved) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            if let next = saved.next {
                // Without a dose the date is already the only thing on the screen.
                if saved.given != nil { Text("Next: \(next.long)").font(.cardTitle) }
                if app.permission != .on { Text("Reminders are off.").foregroundStyle(Color.textQuiet) }
            } else {
                Text("No next date yet").font(.cardTitle)
                Text("Ask your vet, then add it here. Until then TailDue cannot remind you.").foregroundStyle(Color.textQuiet)
            }
        }
    }

    /// Promises only the reminders that will really come.
    private func offer(_ saved: AddMachine.Saved, next: Day) -> some View {
        let days = app.today.days(until: next)
        return VStack(alignment: .leading, spacing: Space.s3) {
            Group {
                if days <= 0 {
                    saved.given == nil ? Text("Want a reminder every week until it is given?") : Text("Want a reminder every week until the next dose?")
                } else {
                    Text("Want a reminder before \(next.long)?")
                }
            }
            .font(.cardTitle)
            Group {
                if days == 0 { Text("It is due today.") }
                else if days < 0 { Text("It was due on \(next.long).") }
                else if days > 14 { Text("One 14 days before, one the day before and one on the day.") }
                else if days > 1 { Text("One the day before and one on the day.") }
                else { Text("One on the day.") }
            }
            .foregroundStyle(Color.textQuiet)
            ReminderPreview(line: .init(pet: model.state.name, item: saved.item, due: next, reason: days <= 0 ? .overdue : days > 14 ? .ahead(days: 14) : days > 1 ? .tomorrow : .today))
        }
    }
}

/// The real notification, shown before the phone asks for permission.
private struct ReminderPreview: View {
    let line: PlannedReminder.Line

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            Image(systemName: "book.closed.fill")
                .foregroundStyle(Color.onInk)
                .frame(width: 40, height: 40)
                .background(Color.ink, in: .rect(cornerRadius: Radius.sm))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: line.text).font(.detail.weight(.semibold))
                Text(verbatim: line.advice).font(.detail)
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.panel, in: .rect(cornerRadius: Radius.lg))
        .accessibilityElement(children: .combine)
    }
}
