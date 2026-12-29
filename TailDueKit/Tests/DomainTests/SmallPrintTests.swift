import Domain
import Foundation
import Testing

/// The batch number and the product name of a dose.
struct SmallPrintTests {
    let today = Day(2026, 12, 28)
    let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
    let typed = SmallPrint(product: " Rabivax ", batch: "\tA214 B03\n"), tidy = SmallPrint(product: "Rabivax", batch: "A214 B03")

    // MARK: Recording a dose

    @Test func whatWasTypedIsStoredWithoutSpacesAroundIt() {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.today(today)), .smallPrint(typed), .forward, .forward)
        #expect(run.records.doses.values.map(\.smallPrint) == [tidy])
        run.send(.undo)
        #expect(run.records.doses.isEmpty && run.state.dose.smallPrint == typed, "Undo keeps the answers")
    }

    @Test func nobodyHasToTypeIt() {
        for print in [nil, SmallPrint(), SmallPrint(product: " ", batch: "  ")] {
            var run = AddRun()
            run.addBruno()
            run.send(.choose(.rabies), .when(.today(today)))
            if let print { run.send(.smallPrint(print)) }
            #expect(run.missing == nil)
            run.send(.forward, .forward)
            #expect(run.records.doses.values.map(\.smallPrint) == [SmallPrint()] && run.records.doses.values.allSatisfy(\.smallPrint.isEmpty))
        }
    }

    /// The vet moved the date. That says nothing about the last sticker.
    @Test func aNewNextDateLeavesItAlone() throws {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.today(today)), .smallPrint(typed), .forward, .forward)
        let pet = try #require(run.records.pets.values.first)
        run.state = AddMachine.newSticker(for: pet)
        run.send(.choose(.rabies), .when(.today(today)), .smallPrint(SmallPrint(batch: "other")), .when(.notYet(due: Day(2027, 2, 2))), .forward, .forward)
        #expect(run.records.doses.values.map(\.smallPrint) == [tidy] && run.records.doses.values.map(\.nextDue) == [Day(2027, 2, 2)])
    }

    @Test func theNextStickerOnThePageStartsEmpty() {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.today(today)), .smallPrint(typed), .forward, .forward, .nextFromSamePage)
        #expect(run.state.step == .sticker && run.state.dose.smallPrint == nil)
    }

    /// A draft written by an older version has no word about it, and must still open after the update.
    @Test func draftsOfOlderVersionsAreStillRead() throws {
        var run = AddRun(), visit = VisitRun(Records(pets: [bruno], items: [], doses: []))
        run.addBruno()
        run.send(.choose(.deworming), .when(.today(today)))
        visit.send(.pet(bruno.id), .forward, .treatment(Treatment(.deworming), pet: bruno.id))
        let old = try JSONEncoder().encode(run.state), oldVisit = try JSONEncoder().encode(visit.state)
        #expect([old, oldVisit].allSatisfy { !String(decoding: $0, as: UTF8.self).contains("smallPrint") }, "without it a draft looks the way it did before")
        #expect(try JSONDecoder().decode(AddMachine.State.self, from: old).dose == run.state.dose)
        #expect(try JSONDecoder().decode(VisitMachine.State.self, from: oldVisit).given == visit.state.given)

        run.send(.smallPrint(typed))
        visit.send(.smallPrint(typed, visit.state.given[0].id))
        #expect(try JSONDecoder().decode(AddMachine.State.self, from: JSONEncoder().encode(run.state)).dose.smallPrint == typed)
        #expect(try JSONDecoder().decode(VisitMachine.State.self, from: JSONEncoder().encode(visit.state)).given.map(\.smallPrint) == [typed])
    }

    @Test func inAVisitEveryDoseHasItsOwn() throws {
        let loki = Pet(id: UUID(), name: "Loki", kind: .cat, tint: .sand, added: .distantPast), rabies = Treatment(.vaccine, "Rabies")
        var run = VisitRun(Records(pets: [bruno, loki], items: [], doses: []))
        run.send(.pet(bruno.id), .pet(loki.id), .forward, .treatment(rabies, pet: bruno.id), .treatment(rabies, pet: loki.id), .forward)
        run.send(.smallPrint(typed, .init(pet: loki.id, treatment: rabies)), .smallPrint(typed, .init(pet: loki.id, treatment: Treatment(.deworming))), .forward)
        let saved = try #require(run.state.saved)
        #expect(saved.doses.map { run.records.doses[$0.id]?.smallPrint } == [bruno, loki].map { $0 == loki ? tidy : SmallPrint() })
    }

    // MARK: A dose that is recorded already

    @Test func itCanBeAddedCorrectedAndTakenOutLater() throws {
        let rabies = TrackedItem(id: UUID(), petID: bruno.id, kind: .vaccine, name: "Rabies"), page = BookletPhoto(id: UUID(), petID: bruno.id, added: .distantPast)
        let dose = Dose(id: UUID(), itemID: rabies.id, given: Day(2026, 3, 14), nextDue: Day(2027, 3, 14), recorded: .distantPast, photo: page.id, vet: "Dr Mehta")
        var records = Records(pets: [bruno], items: [rabies], doses: [dose], booklet: [page]), before = dose
        for print in [typed, SmallPrint(batch: "A214B08"), SmallPrint()] {
            var form = FormMachine(before, isNew: false), draft = before
            draft.smallPrint = print
            #expect(form.canSave && form.handle(.edit(draft), newID: UUID.init).isEmpty && form.isChanged)
            let effects = form.handle(.save, newID: UUID.init)
            guard case .store(let changes, let request)? = effects.first else { Issue.record("nothing was stored"); return }
            records.apply(changes)
            #expect(form.handle(.stored(request), newID: UUID.init) == [.finish(.saved)])
            before.smallPrint = print.tidy
            #expect(records.doses[dose.id] == before, "nothing else about the dose changes")
        }
        var form = FormMachine(dose, isNew: false), spaces = dose
        spaces.smallPrint.batch = " "
        #expect(form.handle(.edit(spaces), newID: UUID.init).isEmpty && !form.isChanged && form.handle(.save, newID: UUID.init) == [.finish(.unchanged)])
        #expect(form.handle(.delete, newID: UUID.init).isEmpty, "a dose is not deleted here")
    }

    // MARK: The card

    @Test func theCardShowsABatchColumnOnlyWhenThereIsSomethingInIt() throws {
        let rabies = TrackedItem(id: UUID(), petID: bruno.id, kind: .vaccine, name: "Rabies"), older = SmallPrint(batch: "OLD"), product = SmallPrint(product: "Rabivax")
        func card(_ newest: SmallPrint) throws -> VaccineCard {
            let doses = [(Day(2025, 3, 14), older), (Day(2026, 3, 14), newest)].map { Dose(id: UUID(), itemID: rabies.id, given: $0.0, nextDue: nil, recorded: .distantPast, smallPrint: $0.1) }
            return try #require(VaccineCard(of: bruno, in: Records(pets: [bruno], items: [rabies], doses: doses), on: today))
        }
        #expect(try !card(SmallPrint()).hasBatches && !card(product).hasBatches && card(tidy).hasBatches, "the card is about the newest dose")
    }
}
