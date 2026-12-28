import Domain
import Foundation
import Testing

struct VetTests {
    struct Same: Decodable { let about: String, a: String, b: String, same: Bool }
    struct Dial: Decodable { let about: String, typed: String, dial: String? }

    let today = Day(2026, 12, 28)
    let mehta = Vet(id: UUID(), name: "Dr Mehta", clinic: "City Pet Clinic", phones: [.init("+91 98765 43210", label: "work")])
    let paws = Vet(id: UUID(), clinic: "Paws 24-hour Clinic", phones: [.init("022 2640 1234")])
    let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
    let kaju = Pet(id: UUID(), name: "Kaju", kind: .cat, tint: .sand, added: .distantPast)

    @Test func sharedExamplesOfNumbers() throws {
        for example in try SharedCases.read("same-number", as: Same.self) {
            #expect(Vet.Phone(example.a).isSame(as: Vet.Phone(example.b)) == example.same, "\(example.about)")
            #expect(Vet.Phone(example.b).isSame(as: Vet.Phone(example.a)) == example.same, "\(example.about), the other way round")
        }
        for example in try SharedCases.read("dial-number", as: Dial.self) { #expect(Vet.Phone(example.typed).dial == example.dial, "\(example.about)") }
    }

    @Test func messageGoesToTheMobileAndCallToTheMainNumber() {
        let vet = Vet(id: UUID(), clinic: "Rao Pet Care", phones: [.init("ask at the desk"), .init("022 2640 1234", label: "work"), .init("98765 43210", label: "mobile", isMobile: true)])
        #expect(vet.call?.label == "work" && vet.message?.label == "mobile")
        #expect(mehta.message == mehta.call && Vet(id: UUID(), name: "Dr Rao").call == nil)
        #expect(mehta.title == "Dr Mehta" && mehta.place == "City Pet Clinic" && paws.title == "Paws 24-hour Clinic" && paws.place == nil)
    }

    @Test func aNewVetBecomesTheUsualOneOnlyWhereThereIsNone() {
        var records = Records(pets: [bruno, kaju], items: [], doses: [], vets: [mehta, paws])
        records.apply(records.linking(mehta.id, to: [bruno.id]))
        records.apply(records.linking(paws.id, to: [bruno.id, kaju.id]))
        #expect(records.pets[bruno.id]?.usualVet == mehta.id && records.pets[kaju.id]?.usualVet == paws.id)
        #expect(records.pets(of: paws.id).map(\.name) == ["Bruno", "Kaju"])
        #expect(records.linking(paws.id, to: [bruno.id, kaju.id]).isEmpty, "saving again changes nothing")
        records.apply(records.linking(paws.id, to: [bruno.id, kaju.id], usualFor: bruno.id))
        #expect(records.pets[bruno.id]?.usualVet == paws.id && records.pets[bruno.id]?.vets == [mehta.id, paws.id])
    }

    @Test func removingAVetUnlinksPetsAndCanBeTakenBack() {
        let rabies = TrackedItem(id: UUID(), petID: bruno.id, kind: .vaccine, name: "Rabies")
        let dose = Dose(id: UUID(), itemID: rabies.id, given: today, nextDue: nil, recorded: .distantPast, vet: "Dr Mehta")
        var records = Records(pets: [bruno, kaju], items: [rabies], doses: [dose], vets: [mehta, paws])
        records.apply(records.linking(mehta.id, to: [bruno.id]) + records.linking(paws.id, to: [kaju.id]))
        records.apply(records.linking(paws.id, to: [bruno.id, kaju.id]))
        let before = records, undo = records.undo(of: [.deleteVet(mehta.id)])
        records.apply([.deleteVet(mehta.id)])
        #expect(records.pets[bruno.id]?.usualVet == nil && records.pets[bruno.id]?.vets == [paws.id], "no other vet takes over by itself")
        #expect(records.doses[dose.id]?.vet == "Dr Mehta")
        records.apply(undo)
        #expect(records == before)
    }

    @Test func aPetNeverPointsAtAVetThatIsNotThere() {
        var pet = bruno
        (pet.vets, pet.usualVet) = ([mehta.id, UUID()], paws.id)
        let records = Records(pets: [pet], items: [], doses: [], vets: [mehta, paws])
        #expect(records.pets[pet.id]?.vets == [mehta.id] && records.pets[pet.id]?.usualVet == nil)
    }

    @Test func aTickSaysWhatItDoes() {
        var records = Records(pets: [bruno, kaju], items: [], doses: [], vets: [mehta, paws])
        records.apply(records.linking(mehta.id, to: [bruno.id]))
        func link(_ vet: Vet, _ pet: Pet, _ ticked: Bool, for chosen: UUID? = nil) -> VetLink { VetLink(vet.id, records.pets[pet.id]!, ticked: ticked, usualFor: chosen, records: records) }
        #expect(link(mehta, bruno, true) == .isUsual && link(mehta, bruno, false) == .losesUsual)
        #expect(link(mehta, kaju, true) == .becomesUsual && link(mehta, kaju, false) == .none)
        #expect(link(paws, bruno, true) == .other(mehta, isTicked: true) && link(paws, bruno, false) == .other(mehta, isTicked: false))
        #expect(link(paws, bruno, true, for: bruno.id) == .becomesUsual)
    }

    // MARK: The vet of a dose

    @Test func theUsualVetIsFilledInOnlyForToday() {
        var records = Records(pets: [bruno], items: [], doses: [], vets: [mehta, paws])
        records.apply(records.linking(mehta.id, to: [bruno.id]))
        let pet = records.pets[bruno.id]!
        var dose = DoseDraft(when: .today(today))
        #expect(dose.vet(of: pet, today: today) == mehta.id)
        dose.giver = .nobodyNoted
        #expect(dose.vet(of: pet, today: today) == nil)
        dose.giver = .vet(paws.id)
        #expect(dose.vet(of: pet, today: today) == nil, "not a vet of this pet")
        #expect(DoseDraft(when: .picked(today.adding(days: -1))).vet(of: pet, today: today) == nil)
        #expect(DoseDraft(when: .today(today.adding(days: -1))).vet(of: pet, today: today) == nil, "a draft of yesterday")
        #expect(DoseDraft(when: .notYet(due: today)).vet(of: pet, today: today) == nil)
    }
}
