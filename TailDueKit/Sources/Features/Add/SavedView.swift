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
                    DoseSticker(title: .filled(Text(verbatim: saved.item.title)), detail: Text(verbatim: model.state.name), symbol: saved.item.symbol, color: model.state.tint.color,
                                nextDue: .filled(saved.next.map { Text($0.short) } ?? Text("Not entered")), mark: saved.given.map { .given(Text($0.short)) } ?? .notYet, lands: true) {
                        PetFace(kind: model.state.kind, photo: model.state.photo.photo, color: .ready(.surface))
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
                    if let next = model.waiting.first {
                        Button("Next: \(next.item?.title ?? "") for \(next.name)") { model.goOn() }.buttonStyle(.wide())
                    }
                    if model.state.page != nil { Button("Add another dose from this photo") { model.send(.nextFromSamePage) }.buttonStyle(.wide(.second)).disabled(model.isSaving) }
                    // Closing goes back to where the owner came from, and only sometimes is that the due list.
                    Button(app.place == .due && model.state.page == nil ? "See the due list" : "Done") { model.close() }.buttonStyle(.wide(model.waiting.isEmpty ? .main : .quiet))
                }
            }
        }
    }

    private func offers(_ saved: AddMachine.Saved) -> Bool { saved.next != nil && !saved.isOlder && (app.shouldOfferReminders || isAsking) }

    private func answer(turnOn: Bool) {
        isAsking = true
        Task {
            await app.answerOffer(turnOn: turnOn)
            // A page often has more stickers, and a reminder can be about more than one dose.
            if model.state.page == nil && model.waiting.isEmpty { model.close() } else { isAsking = false }
        }
    }

    @ViewBuilder private func summary(_ saved: AddMachine.Saved) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            if saved.isOlder {
                Text("Saved").font(.cardTitle)
                Text("A newer dose is already in the booklet, so the next date stays as it was.").foregroundStyle(Color.textQuiet)
            } else if let next = saved.next {
                Text("Saved").font(.cardTitle)
                Group {
                    if next < app.today {
                        if app.permission == .on { Text("It is overdue. You get a reminder every week until the next dose is recorded.") }
                        else { Text("It is shown as overdue. Reminders are off, so the phone will not remind you.") }
                    } else if app.permission == .on { Text("You get reminders for \(next.long).") } else { Text("Reminders are off, so the phone will not tell you when it is due.") }
                }
                .foregroundStyle(Color.textQuiet)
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
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("Should TailDue remind you?").font(.question).accessibilityAddTraits(.isHeader)
                Group {
                    if days < 0 { Text("It is overdue. You get a reminder every week until the next dose is recorded.") }
                    else if days == 0 { Text("It is due today. You get a reminder every week until the next dose is recorded.") }
                    else if days > 14 { Text("Three reminders for \(next.long): 14 days before, the day before and on the day.") }
                    else if days > 1 { Text("Two reminders for \(next.long): the day before and on the day.") }
                    else { Text("One reminder tomorrow, on the day.") }
                }
                .foregroundStyle(Color.textQuiet)
            }
            if let pet = model.state.pet {
                ReminderPreview(line: .init(pet: pet, item: saved.item, due: next, reason: days <= 0 ? .overdue : days > 14 ? .ahead(days: 14) : days > 1 ? .tomorrow : .today))
            }
        }
    }
}
