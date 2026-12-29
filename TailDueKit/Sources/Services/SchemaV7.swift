import Foundation
import SwiftData

/// Adds the batch number and the product name of a dose. A later version is added beside this one, never edited in place, so an owner's records survive every
/// update. Every value has a default and nothing is unique, which keeps syncing possible later.
enum SchemaV7: VersionedSchema {
    static let versionIdentifier = Schema.Version(7, 0, 0)
    static var models: [any PersistentModel.Type] { [PetRecord.self, ItemRecord.self, DoseRecord.self, PhotoRecord.self, VetRecord.self, PlanRecord.self, WeightRecord.self, AllergyRecord.self, NoteRecord.self] }

    @Model final class PetRecord {
        var id = UUID()
        var name = ""
        var kind = ""
        /// "sky", or "#1E90FF" for a colour the owner mixed.
        var tint = ""
        var photo: UUID?
        var archived: String?
        var added = Date.distantPast
        /// The ID of one of `vets`.
        var usualVet: UUID?
        var breed = ""
        var sex: String?
        /// "2022-06-14", "2022-06" or "2022", as exactly as the owner knows it.
        var birth: String?
        var chip = ""
        @Relationship(deleteRule: .cascade, inverse: \ItemRecord.pet) var items: [ItemRecord]? = []
        @Relationship(deleteRule: .cascade, inverse: \PhotoRecord.pet) var booklet: [PhotoRecord]? = []
        @Relationship(deleteRule: .cascade, inverse: \WeightRecord.pet) var weights: [WeightRecord]? = []
        @Relationship(deleteRule: .cascade, inverse: \AllergyRecord.pet) var allergies: [AllergyRecord]? = []
        @Relationship(deleteRule: .cascade, inverse: \NoteRecord.pet) var notes: [NoteRecord]? = []
        @Relationship(deleteRule: .nullify, inverse: \VetRecord.pets) var vets: [VetRecord]? = []

        init() {}
    }

    @Model final class ItemRecord {
        var id = UUID()
        var kind = ""
        var name = ""
        var firstDue: String?
        var pet: PetRecord?
        @Relationship(deleteRule: .cascade, inverse: \DoseRecord.item) var doses: [DoseRecord]? = []
        @Relationship(deleteRule: .cascade, inverse: \PlanRecord.item) var plan: PlanRecord?

        init() {}
    }

    @Model final class DoseRecord {
        var id = UUID()
        /// Days are text such as 2027-12-28, because a moment in time would move when the owner travels.
        var given = ""
        var nextDue: String?
        var recorded = Date.distantPast
        /// The ID of a photo in the booklet of the same pet.
        var photo: UUID?
        /// The name as it was then, so it outlives the vet's own record.
        var vet: String?
        /// Empty for most doses.
        var product = ""
        var batch = ""
        var item: ItemRecord?

        init() {}
    }

    @Model final class PhotoRecord {
        /// Also the name of the file.
        var id = UUID()
        var added = Date.distantPast
        var isDone = false
        var pet: PetRecord?

        init() {}
    }

    @Model final class WeightRecord {
        var id = UUID()
        var day = ""
        /// Whole grams, also when the owner types pounds.
        var grams = 0
        var recorded = Date.distantPast
        var pet: PetRecord?

        init() {}
    }

    @Model final class AllergyRecord {
        var id = UUID()
        var what = ""
        var happened = ""
        /// Empty when the owner is not sure.
        var level: String?
        var added = Date.distantPast
        var pet: PetRecord?

        init() {}
    }

    @Model final class NoteRecord {
        var id = UUID()
        var day = ""
        var text = ""
        var recorded = Date.distantPast
        var pet: PetRecord?

        init() {}
    }

    @Model final class VetRecord {
        var id = UUID()
        var name = ""
        var clinic = ""
        /// The numbers with their labels, main one first, as JSON. They are only ever read together.
        var phones = Data("[]".utf8)
        /// Main one first.
        var addresses: [String] = []
        var email = ""
        var note = ""
        var copied: String?
        var pets: [PetRecord]? = []

        init() {}
    }

    @Model final class PlanRecord {
        /// The ID of the newest dose when the owner said it.
        var after: UUID?
        var booked: String?
        var again: String?
        var item: ItemRecord?

        init() {}
    }
}
