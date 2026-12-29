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
                let name = model.state.name, color = model.state.tint.color, isHappy = isHappy(saved)
                SavedPark(isHappy: isHappy, title: isHappy ? Text("Done!") : Text("Saved"),
                          detail: saved.given == nil ? Text("\(saved.item.title) for \(name)") : Text("\(name)’s \(saved.item.title) is in the booklet"),
                          pets: [.init(app.photos.picture(kind: model.state.kind, photo: model.state.photo.photo), color: color)]) {
                    DoseSticker(title: .filled(Text(verbatim: saved.item.title)), detail: Text(verbatim: name), symbol: saved.item.symbol, color: color,
                                nextDue: .filled(saved.next.map { Text($0.short) } ?? Text("Not entered")), mark: saved.given.map { .given(Text($0.short)) } ?? .notYet, batch: saved.given == nil ? .none : model.state.dose.smallPrint?.onSticker ?? .none, lands: true, turn: -3) {}
                } content: {
                    if offers(saved), let next = saved.next { offer(saved, next: next) } else { summary(saved) }
                }
            }
            .toolbar { ToolbarItem(placement: .primaryAction) { Button("Undo") { model.send(.undo) }.disabled(model.isSaving) } }
            .bottomBar {
                if model.state.work == .failed { Text("Could not undo. Try again.").font(.detail).foregroundStyle(Color.overdue) }
                if offers(saved) {
                    Button("Turn on reminders") { answer(turnOn: true) }.buttonStyle(.wide()).disabled(isAsking)
                    Button("Not now") { answer(turnOn: false) }.buttonStyle(.wide(.quiet)).disabled(isAsking)
                } else {
                    if model.state.page != nil { Button("Add another dose from this photo") { model.send(.nextFromSamePage) }.buttonStyle(.wide(.second)).disabled(model.isSaving) }
                    // Closing goes back to where the owner came from, and only sometimes is that the due list.
                    Button(app.place == .due && model.state.page == nil ? "See the due list" : "Done") { model.close() }.buttonStyle(.wide())
                }
            }
        }
    }

    /// A dose without a next date, or with one that has passed, still needs something from the owner.
    private func isHappy(_ saved: AddMachine.Saved) -> Bool { saved.given != nil && (saved.isOlder || saved.next.map { $0 >= app.today } ?? false) }

    private func offers(_ saved: AddMachine.Saved) -> Bool { saved.next != nil && !saved.isOlder && (app.shouldOfferReminders || isAsking) }

    private func answer(turnOn: Bool) {
        isAsking = true
        Task {
            await app.answerOffer(turnOn: turnOn)
            // A page often has more stickers.
            if model.state.page == nil { model.close() } else { isAsking = false }
        }
    }

    @ViewBuilder private func summary(_ saved: AddMachine.Saved) -> some View {
        VStack(spacing: Space.s2) {
            if saved.isOlder {
                Text("A newer dose is already in the booklet, so the next date stays as it was.").foregroundStyle(Color.textQuiet)
            } else if let next = saved.next {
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
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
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
                    else if let ahead = app.settings.reminders.daysAhead(for: next, today: app.today) { Text("Three reminders for \(next.long): \(ahead) days before, the day before and on the day.") }
                    else if days > 1 { Text("Two reminders for \(next.long): the day before and on the day.") }
                    else { Text("One reminder tomorrow, on the day.") }
                }
                .foregroundStyle(Color.textQuiet)
            }
            if let pet = model.state.pet {
                ReminderPreview(line: .first(for: saved.item, of: pet, due: next, today: app.today, app.settings.reminders))
            }
        }
    }
}
