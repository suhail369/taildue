import Foundation

/// Which pets a vet sees. A pet has one usual vet at most, and only the owner chooses a new one.
extension Records {
    public var petsByName: [Pet] {
        pets.values.sorted {
            let order = $0.name.localizedStandardCompare($1.name)
            return order == .orderedSame ? $0.id.uuidString < $1.id.uuidString : order == .orderedAscending
        }
    }

    public var vetsByName: [Vet] {
        vets.values.sorted {
            let order = $0.title.localizedStandardCompare($1.title)
            return order == .orderedSame ? $0.id.uuidString < $1.id.uuidString : order == .orderedAscending
        }
    }

    /// Without archived pets, whose links stay as they were.
    public func pets(of vet: UUID) -> [Pet] { petsByName.filter { $0.archived == nil && $0.vets.contains(vet) } }

    public func usualVet(of pet: Pet) -> Vet? { pet.usualVet.flatMap { vets[$0] } }

    /// Another vet that has one of these numbers.
    public func owner(of phones: [Vet.Phone], except vet: UUID) -> Vet? {
        vetsByName.first { other in other.id != vet && other.phones.contains { saved in phones.contains { $0.isSame(as: saved) } } }
    }

    /// Links the vet to exactly these pets. It becomes the usual vet of a newly linked pet that has none, and of `chosen` in any case.
    public func linking(_ vet: UUID, to ticked: Set<UUID>, usualFor chosen: UUID? = nil) -> [Change] {
        petsByName.filter { $0.archived == nil }.compactMap { old in
            var pet = old
            if ticked.contains(pet.id) {
                if pet.id == chosen || pet.usualVet == nil && !pet.vets.contains(vet) { pet.usualVet = vet }
                pet.vets.insert(vet)
            } else {
                pet.vets.remove(vet)
                if pet.usualVet == vet { pet.usualVet = nil }
            }
            return pet == old ? nil : .savePet(pet)
        }
    }
}

/// What a tick means for one pet, said beside its name before anything is saved.
public enum VetLink: Equatable, Sendable {
    case isUsual, becomesUsual, losesUsual, none
    /// Another vet is the usual one and stays it.
    case other(Vet, isTicked: Bool)

    public init(_ vet: UUID, _ pet: Pet, ticked: Bool, usualFor chosen: UUID?, records: Records) {
        if pet.usualVet == vet { self = ticked ? .isUsual : .losesUsual }
        else if ticked, pet.id == chosen || pet.usualVet == nil && !pet.vets.contains(vet) { self = .becomesUsual }
        else { self = records.usualVet(of: pet).map { .other($0, isTicked: ticked) } ?? .none }
    }
}
