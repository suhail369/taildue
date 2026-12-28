import Foundation

/// What a form about a pet fills in.
public protocol Fillable: Equatable, Sendable {
    /// Without spaces around what was typed.
    var tidy: Self { get }
    /// Enough is there to save it.
    var isComplete: Bool { get }
    var save: [Records.Change] { get }
    /// Nil for something that this form cannot delete.
    var delete: [Records.Change]? { get }
}

/// Filling in one form and saving it: a pet's details, an allergy, a note or a city licence.
///
///     filling in ──▶ saving ──▶ finished
///         ▲            │
///         └── failed ◀─┘
public struct FormMachine<Draft: Fillable>: Equatable, Sendable {
    public enum Outcome: Equatable, Sendable { case added, saved, deleted, unchanged }
    public enum Work: Equatable, Sendable { case idle, saving(UUID, Outcome), failed }

    public enum Event: Equatable, Sendable {
        case edit(Draft)
        case save, delete
        case stored(UUID), notStored(UUID)
    }

    public enum Effect: Equatable, Sendable {
        case store([Records.Change], request: UUID)
        case finish(Outcome)
    }

    public private(set) var draft: Draft
    public private(set) var work = Work.idle
    public let isNew: Bool
    private let start: Draft

    public init(_ draft: Draft, isNew: Bool) { (self.draft, start, self.isNew) = (draft, draft, isNew) }

    public var isSaving: Bool { if case .saving = work { true } else { false } }
    public var canSave: Bool { draft.tidy.isComplete && !isSaving }
    /// Leaving now would lose something.
    public var isChanged: Bool { draft.tidy.save != start.tidy.save }

    public mutating func handle(_ event: Event, newID: () -> UUID) -> [Effect] {
        if case .saving(let request, let outcome) = work {
            switch event {
            case .stored(request):
                work = .idle
                return [.finish(outcome)]
            case .notStored(request): work = .failed
            default: break
            }
            return []
        }
        switch event {
        case .edit(let new): (draft, work) = (new, .idle)
        case .save where canSave:
            return isNew || isChanged ? store(draft.tidy.save, isNew ? .added : .saved, newID()) : [.finish(.unchanged)]
        case .delete:
            if !isNew, let changes = start.delete { return store(changes, .deleted, newID()) }
        default: break
        }
        return []
    }

    private mutating func store(_ changes: [Records.Change], _ outcome: Outcome, _ request: UUID) -> [Effect] {
        work = .saving(request, outcome)
        return [.store(changes, request: request)]
    }
}

extension Allergy: Fillable {
    public var tidy: Allergy {
        var tidy = self
        (tidy.what, tidy.happened) = (what.trimmingCharacters(in: .whitespacesAndNewlines), happened.trimmingCharacters(in: .whitespacesAndNewlines))
        return tidy
    }
    public var isComplete: Bool { !what.isEmpty }
    public var save: [Records.Change] { [.saveAllergy(self)] }
    public var delete: [Records.Change]? { [.deleteAllergy(id)] }
}

extension PetNote: Fillable {
    public var tidy: PetNote {
        var tidy = self
        tidy.text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return tidy
    }
    public var isComplete: Bool { !text.isEmpty }
    public var save: [Records.Change] { [.saveNote(self)] }
    public var delete: [Records.Change]? { [.deleteNote(id)] }
}

/// Everything on the "Details" form.
public struct DetailsDraft: Fillable {
    /// With what was typed. `save` adds the photo and the birthday.
    public var pet: Pet
    public var photo: PhotoDraft
    public var birth: BirthDraft

    public init(_ pet: Pet) { (self.pet, photo, birth) = (pet, PhotoDraft(pet.photo), BirthDraft(pet.birth)) }

    public var tidy: DetailsDraft {
        var tidy = self
        for field in [\Pet.name, \.breed, \.chip] { tidy.pet[keyPath: field] = pet[keyPath: field].trimmingCharacters(in: .whitespacesAndNewlines) }
        return tidy
    }
    public var isComplete: Bool { !pet.name.isEmpty && !photo.isAdding && !birth.isUnfinished }
    public var save: [Records.Change] {
        var pet = pet
        (pet.photo, pet.birth) = (photo.photo, birth.birth)
        return [.savePet(pet)]
    }
    /// A pet is deleted on its own page, after a question.
    public var delete: [Records.Change]? { nil }
}
