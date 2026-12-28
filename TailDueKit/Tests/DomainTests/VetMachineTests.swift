import Domain
import Foundation
import Testing

struct VetMachineTests {
    let clock = AppClock(now: { Day(2026, 12, 28).date(hour: 12, in: .gmt) }, timeZone: { .gmt }, newID: { UUID() })
    let mehta = Vet(id: UUID(), name: "Dr Mehta", clinic: "City Pet Clinic", phones: [.init("+91 98765 43210")])
    let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
    let rao = ContactCopy(name: "Dr Anand Rao", clinic: "Rao Pet Care", phones: [.init("98000 00002", label: "mobile", isMobile: true), .init("98000 00003", label: "work")], addresses: ["Station Road, Pune"], email: "")

    var records: Records {
        var records = Records(pets: [bruno], items: [], doses: [], vets: [mehta])
        records.apply(records.linking(mehta.id, to: [bruno.id]))
        return records
    }

    /// Runs the events and lets storage say yes to everything.
    func run(_ start: VetMachine.State, _ records: inout Records, _ events: VetMachine.Event...) -> (VetMachine.State, finished: UUID?) {
        var state = start, finished: UUID?, waiting = events
        while !waiting.isEmpty {
            let (next, effects) = VetMachine.handle(waiting.removeFirst(), in: state, context: .init(clock: clock, records: records))
            state = next
            for effect in effects {
                switch effect {
                case .store(let changes, let request):
                    records.apply(changes)
                    waiting.insert(.stored(request), at: 0)
                case .finish(let vet, _): finished = vet
                }
            }
        }
        return (state, finished)
    }

    @Test func aContactWithTwoNumbersAsksWhichOneToCall() {
        var records = records
        let start = VetMachine.new(id: UUID())
        let (asked, _) = run(start, &records, .contact(rao))
        #expect(asked.step == .number && records == self.records, "nothing is saved yet")
        let (form, _) = run(asked, &records, .mainPhone(1))
        #expect(form.step == .form && form.isFromContacts && form.draft.phones.map(\.label) == ["work", "mobile"])
        let (_, finished) = run(form, &records, .tick(bruno.id), .save)
        let vet = records.vets[start.vetID]
        #expect(finished == start.vetID && vet?.phones.count == 2 && vet?.call?.label == "work" && vet?.copied == Day(2026, 12, 28))
        #expect(records.pets[bruno.id]?.vets.count == 2 && records.pets[bruno.id]?.usualVet == mehta.id, "the usual vet stays")
    }

    @Test func aContactWithoutNumberOrNameGoesStraightToTheForm() {
        var records = records
        let clinic = ContactCopy(name: "Happy Tails", clinic: "Happy Tails", phones: [.init(" ")], addresses: ["", "12 Station Road"], email: "")
        let (form, _) = run(VetMachine.new(id: UUID()), &records, .contact(clinic))
        #expect(form.step == .form && form.draft.name.isEmpty && form.draft.clinic == "Happy Tails" && !form.draft.hasNumber && form.draft.addresses == ["12 Station Road"])
        #expect(form.draft.phones.count == 1, "one empty field to type a number in")
    }

    @Test func severalAddressesAskToo() {
        var records = records, contact = rao
        contact.addresses = ["A", "B"]
        let (state, _) = run(VetMachine.new(id: UUID()), &records, .contact(contact), .mainPhone(0))
        #expect(state.step == .address)
        #expect(run(state, &records, .mainAddress(1)).0.draft.addresses == ["B", "A"])
    }

    @Test func aSavedNumberOffersThatVetFirst() {
        var records = records, contact = rao
        contact.phones.append(.init("098765 43210"))
        let kaju = Pet(id: UUID(), name: "Kaju", kind: .cat, tint: .sand, added: .distantPast)
        records.apply([.savePet(kaju)])
        let (state, _) = run(VetMachine.new(id: UUID(), for: kaju), &records, .contact(contact))
        #expect(state.step == .known(mehta.id, isTyped: false))
        var used = records
        #expect(run(state, &used, .use(mehta.id)).finished == mehta.id && used.vets.count == 1 && used.pets[kaju.id]?.usualVet == mehta.id)
        #expect(used.pets[bruno.id]?.usualVet == mehta.id, "the other pet keeps its link")
        let (added, _) = run(state, &records, .asNew, .mainPhone(0), .save)
        #expect(added.work == .idle && records.vets.count == 2, "two vets can share a number, and it asks only once")
    }

    @Test func aTypedNumberIsCheckedWhenSaving() {
        var records = records, draft = VetDraft()
        (draft.clinic, draft.phones[0].number) = ("New clinic", "098765 43210")
        let (state, _) = run(VetMachine.new(id: UUID()), &records, .byHand, .edit(draft), .save)
        #expect(state.step == .known(mehta.id, isTyped: true) && records == self.records)
        #expect(run(state, &records, .asNew).finished == state.vetID && records.vets.count == 2)
    }

    @Test func aNameOrAClinicIsNeeded() {
        var records = records, draft = VetDraft()
        draft.phones[0].number = "1962"
        draft.name = "  "
        #expect(run(VetMachine.new(id: UUID()), &records, .byHand, .edit(draft), .save).finished == nil && records == self.records)
    }

    @Test func choosingAnotherUsualVet() {
        var records = records
        let paws = Vet(id: UUID(), clinic: "Paws")
        records.apply([.saveVet(paws)])
        #expect(run(VetMachine.new(id: UUID(), for: records.pets[bruno.id]), &records, .use(paws.id)).finished == paws.id)
        #expect(records.pets[bruno.id]?.usualVet == paws.id && records.pets[bruno.id]?.vets.count == 2)
    }

    @Test func changingAVetKeepsWhatTheFormDoesNotShow() {
        var records = records, gone = bruno
        gone.archived = Day(2026, 1, 1)
        records.apply([.savePet(gone)] + records.linking(mehta.id, to: []))
        var linked = gone
        (linked.vets, linked.usualVet) = ([mehta.id], mehta.id)
        records.apply([.savePet(linked)])
        let start = VetMachine.change(mehta, records: records)
        #expect(start.ticked.isEmpty)
        var draft = start.draft
        draft.name = "Dr S. Mehta"
        #expect(run(start, &records, .edit(draft), .save).finished == mehta.id)
        #expect(records.vets[mehta.id]?.name == "Dr S. Mehta" && records.pets[bruno.id]?.usualVet == mehta.id, "an archived pet keeps its vet")
    }

    @Test func replacingFromContactsKeepsTheNoteAndNeverMeetsItself() {
        var vet = mehta
        vet.note = "Closed on Sunday"
        var records = Records(pets: [], items: [], doses: [], vets: [vet]), contact = rao
        contact.phones = [.init("98765 43210")]
        let (state, _) = run(VetMachine.change(vet, records: records), &records, .contact(contact))
        #expect(state.step == .form && state.draft.note == "Closed on Sunday" && state.draft.name == "Dr Anand Rao")
    }

    @Test func aLateOrDoubleAnswerDoesNothing() {
        var draft = VetDraft()
        draft.name = "Dr Rao"
        let context = VetMachine.Context(clock: clock, records: records)
        var state = VetMachine.new(id: UUID())
        for event in [VetMachine.Event.byHand, .edit(draft), .save] { state = VetMachine.handle(event, in: state, context: context).0 }
        #expect(VetMachine.handle(.save, in: state, context: context).1.isEmpty, "a second tap")
        #expect(VetMachine.handle(.stored(UUID()), in: state, context: context).0 == state)
        guard case .saving(let request, _) = state.work else { Issue.record("not saving"); return }
        let (failed, effects) = VetMachine.handle(.notStored(request), in: state, context: context)
        #expect(failed.work == .failed && failed.step == .form && failed.draft == draft && effects.isEmpty, "what was typed is still there")
    }
}
