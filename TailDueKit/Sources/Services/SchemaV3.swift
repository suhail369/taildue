import Foundation
import SwiftData

/// Adds the booklet photos. A later version is added beside this one, never edited in place, so an owner's records
/// survive every update. Every value has a default and nothing is unique, which keeps syncing possible later.
enum SchemaV3: VersionedSchema {
    static let versionIdentifier = Schema.Version(3, 0, 0)
    static var models: [any PersistentModel.Type] { [PetRecord.self, ItemRecord.self, DoseRecord.self, PhotoRecord.self] }

    @Model final class PetRecord {
        var id = UUID()
        var name = ""
        var kind = ""
        /// "sky", or "#1E90FF" for a colour the owner mixed.
        var tint = ""
        var photo: UUID?
        var archived: String?
        var added = Date.distantPast
        @Relationship(deleteRule: .cascade, inverse: \ItemRecord.pet) var items: [ItemRecord]? = []
        @Relationship(deleteRule: .cascade, inverse: \PhotoRecord.pet) var booklet: [PhotoRecord]? = []

        init() {}
    }

    @Model final class ItemRecord {
        var id = UUID()
        var kind = ""
        var name = ""
        var firstDue: String?
        var pet: PetRecord?
        @Relationship(deleteRule: .cascade, inverse: \DoseRecord.item) var doses: [DoseRecord]? = []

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
}
