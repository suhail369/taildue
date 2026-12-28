import Foundation
import SwiftData

/// The first version of what is stored. A later version is added beside it, never edited in place,
/// so an owner's records survive every update. Every value has a default and nothing is unique,
/// which keeps syncing possible later.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [PetRecord.self, ItemRecord.self, DoseRecord.self] }

    @Model final class PetRecord {
        var id = UUID()
        var name = ""
        var kind = ""
        var tint = ""
        var archived: String?
        var added = Date.distantPast
        @Relationship(deleteRule: .cascade, inverse: \ItemRecord.pet) var items: [ItemRecord]? = []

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
        var item: ItemRecord?

        init() {}
    }
}

enum Migrations: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

typealias PetRecord = SchemaV1.PetRecord
typealias ItemRecord = SchemaV1.ItemRecord
typealias DoseRecord = SchemaV1.DoseRecord
