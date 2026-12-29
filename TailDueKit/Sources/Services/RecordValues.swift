import Domain
import Foundation

/// A date that cannot be read stops loading instead of being dropped, because a missing due date would look like "nothing due".
func day(_ text: String?) throws -> Day? {
    guard let text else { return nil }
    guard let day = Day(iso: text) else { throw SwiftDataStore.Problem.unreadable(text) }
    return day
}

extension PetRecord {
    func take(_ pet: Pet) {
        (id, name, kind, tint, photo, archived, added) = (pet.id, pet.name, pet.kind.rawValue, pet.tint.text, pet.photo, pet.archived?.iso, pet.added)
        (usualVet, breed, sex, birth, chip) = (pet.usualVet, pet.breed, pet.sex?.rawValue, pet.birth?.text, pet.chip)
    }

    func value() throws -> Pet {
        let born = birth.flatMap(Birth.init)
        if let birth, born == nil { throw SwiftDataStore.Problem.unreadable(birth) }
        return Pet(id: id, name: name, kind: Pet.Kind(rawValue: kind) ?? .other, tint: PetTint(text: tint) ?? .slate, photo: photo, archived: try day(archived), added: added, vets: Set((vets ?? []).map(\.id)), usualVet: usualVet,
                   breed: breed, sex: sex.flatMap(Pet.Sex.init), birth: born, chip: chip)
    }
}

extension ItemRecord {
    func take(_ item: TrackedItem) { (id, kind, name, firstDue) = (item.id, item.kind.rawValue, item.name, item.firstDue?.iso) }

    func value(of pet: UUID) throws -> TrackedItem {
        TrackedItem(id: id, petID: pet, kind: TrackedItem.Kind(rawValue: kind) ?? .vaccine, name: name, firstDue: try day(firstDue))
    }
}

extension DoseRecord {
    func take(_ dose: Dose) {
        (id, given, nextDue, recorded, photo, vet) = (dose.id, dose.given.iso, dose.nextDue?.iso, dose.recorded, dose.photo, dose.vet)
        (product, batch) = (dose.smallPrint.product, dose.smallPrint.batch)
    }

    func value(of item: UUID) throws -> Dose {
        guard let given = try day(given) else { throw SwiftDataStore.Problem.unreadable("") }
        return Dose(id: id, itemID: item, given: given, nextDue: try day(nextDue), recorded: recorded, photo: photo, vet: vet, smallPrint: SmallPrint(product: product, batch: batch))
    }
}

extension PhotoRecord {
    func take(_ photo: BookletPhoto) { (id, added, isDone) = (photo.id, photo.added, photo.isDone) }

    func value(of pet: UUID) -> BookletPhoto { BookletPhoto(id: id, petID: pet, added: added, isDone: isDone) }
}

extension WeightRecord {
    func take(_ weight: Weight) { (id, day, grams, recorded) = (weight.id, weight.day.iso, weight.grams, weight.recorded) }

    func value(of pet: UUID) throws -> Weight {
        guard let day = Day(iso: day) else { throw SwiftDataStore.Problem.unreadable(day) }
        return Weight(id: id, petID: pet, day: day, grams: grams, recorded: recorded)
    }
}

extension AllergyRecord {
    func take(_ allergy: Allergy) { (id, what, happened, level, added) = (allergy.id, allergy.what, allergy.happened, allergy.level?.rawValue, allergy.added) }

    func value(of pet: UUID) -> Allergy { Allergy(id: id, petID: pet, what: what, happened: happened, level: level.flatMap(Allergy.Level.init), added: added) }
}

extension NoteRecord {
    func take(_ note: PetNote) { (id, day, text, recorded) = (note.id, note.day.iso, note.text, note.recorded) }

    func value(of pet: UUID) throws -> PetNote {
        guard let day = Day(iso: day) else { throw SwiftDataStore.Problem.unreadable(day) }
        return PetNote(id: id, petID: pet, day: day, text: text, recorded: recorded)
    }
}

extension VetRecord {
    func take(_ vet: Vet) throws {
        (id, name, clinic, phones, addresses) = (vet.id, vet.name, vet.clinic, try JSONEncoder().encode(vet.phones), vet.addresses)
        (email, note, copied) = (vet.email, vet.note, vet.copied?.iso)
    }

    func value() throws -> Vet {
        Vet(id: id, name: name, clinic: clinic, phones: try JSONDecoder().decode([Vet.Phone].self, from: phones), addresses: addresses, email: email, note: note, copied: try day(copied))
    }
}

extension PlanRecord {
    func take(_ plan: VisitPlan) { (after, booked, again) = (plan.after, plan.booked?.iso, plan.again?.iso) }

    func value(of item: UUID) throws -> VisitPlan { VisitPlan(itemID: item, after: after, booked: try day(booked), again: try day(again)) }
}
