import DesignSystem
import Domain
import SwiftUI

/// Every sticker of the visit, stamped after the phone has stored all of them. Then, once, the app offers reminders.
struct VisitSavedView: View {
    let model: VisitModel
    @State private var isAsking = false

    private var app: AppModel { model.app }

    var body: some View {
        if let saved = model.state.saved {
            ScrollView {
                let isHappy = saved.doses.allSatisfy { $0.isOlder || $0.next.map { $0 >= app.today } ?? false }
                SavedPark(isHappy: isHappy, title: isHappy ? Text("Done!") : Text("Saved"), detail: saved.doses.count == 1 ? Text("1 dose recorded") : Text("\(saved.doses.count) doses recorded"),
                          pets: pets(saved).map { .init(app.photos.picture(of: $0), color: $0.tint.color) }) {} content: {
                    VStack(alignment: .leading, spacing: Space.s4) {
                        if let first = upcoming(saved).first, let next = first.next, offers(saved) { offer(first, next: next) } else { summary(saved) }
                        ForEach(Array(saved.doses.enumerated()), id: \.element.id) { index, dose in
                            DoseSticker(title: .filled(Text(verbatim: dose.item.title)), detail: Text(verbatim: dose.pet.name), symbol: dose.item.symbol, color: dose.pet.tint.color,
                                        nextDue: .filled(dose.next.map { Text($0.short) } ?? Text("Not entered")), mark: .given(Text(saved.day.short)), batch: app.records.doses[dose.id]?.smallPrint.onSticker ?? .none, lands: true, turn: index.isMultiple(of: 2) ? -2 : 2) {
                                PetFace(dose.pet)
                            }
                        }
                    }
                }
            }
            .toolbar { ToolbarItem(placement: .primaryAction) { Button("Undo") { model.send(.undo) }.disabled(model.isSaving) } }
            .bottomBar {
                if model.state.work == .failed { Text("Could not undo. Try again.").font(.detail).foregroundStyle(Color.overdue) }
                if offers(saved) {
                    Button("Turn on reminders") { answer(turnOn: true) }.buttonStyle(.wide()).disabled(isAsking)
                    Button("Not now") { answer(turnOn: false) }.buttonStyle(.wide(.quiet)).disabled(isAsking)
                } else {
                    Button(app.place == .due ? "See the due list" : "Done") { model.close() }.buttonStyle(.wide())
                }
            }
        }
    }

    /// Each pet once, in the order of the stickers.
    private func pets(_ saved: VisitMachine.Saved) -> [Pet] { saved.doses.reduce(into: []) { pets, dose in if !pets.contains(where: { $0.id == dose.pet.id }) { pets.append(dose.pet) } } }

    /// With a next date that counts, the nearest first.
    private func upcoming(_ saved: VisitMachine.Saved) -> [VisitMachine.Saved.Recorded] {
        saved.doses.filter { $0.next != nil && !$0.isOlder }.sorted { $0.next! < $1.next! }
    }

    private func offers(_ saved: VisitMachine.Saved) -> Bool { !upcoming(saved).isEmpty && (app.shouldOfferReminders || isAsking) }

    private func answer(turnOn: Bool) {
        isAsking = true
        Task {
            await app.answerOffer(turnOn: turnOn)
            model.close()
        }
    }

    @ViewBuilder private func summary(_ saved: VisitMachine.Saved) -> some View {
        let open = saved.doses.filter { $0.next == nil && !$0.isOlder }.count, older = saved.doses.filter(\.isOlder).count
        VStack(alignment: .leading, spacing: Space.s2) {
            if !upcoming(saved).isEmpty { app.permission == .on ? Text("TailDue reminds you of each next date.") : Text("Reminders are off, so the phone will not tell you when something is due.") }
            if open == 1 { Text("1 dose has no next date. Ask your vet, then add it from the due list.") }
            if open > 1 { Text("\(open) doses have no next date. Ask your vet, then add them from the due list.") }
            if older > 0 { Text("Where a newer dose is in the booklet, the next date stays as it was.") }
        }
        .foregroundStyle(Color.textQuiet)
    }

    private func offer(_ first: VisitMachine.Saved.Recorded, next: Day) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("Should TailDue remind you?").font(.rowTitle).accessibilityAddTraits(.isHeader)
                Text("You get a reminder for each next date you just added.").foregroundStyle(Color.textQuiet)
            }
            ReminderPreview(line: .first(for: first.item, of: first.pet, due: next, today: app.today, app.settings.reminders))
        }
    }
}
