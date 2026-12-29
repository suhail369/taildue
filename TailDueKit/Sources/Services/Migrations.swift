import SwiftData

enum Migrations: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self, SchemaV3.self, SchemaV4.self, SchemaV5.self, SchemaV6.self, SchemaV7.self] }
    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self), .lightweight(fromVersion: SchemaV2.self, toVersion: SchemaV3.self),
         .lightweight(fromVersion: SchemaV3.self, toVersion: SchemaV4.self), .lightweight(fromVersion: SchemaV4.self, toVersion: SchemaV5.self),
         .lightweight(fromVersion: SchemaV5.self, toVersion: SchemaV6.self), .lightweight(fromVersion: SchemaV6.self, toVersion: SchemaV7.self)]
    }
}

/// The version the app works with.
typealias CurrentSchema = SchemaV7
typealias PetRecord = CurrentSchema.PetRecord
typealias ItemRecord = CurrentSchema.ItemRecord
typealias DoseRecord = CurrentSchema.DoseRecord
typealias PhotoRecord = CurrentSchema.PhotoRecord
typealias WeightRecord = CurrentSchema.WeightRecord
typealias AllergyRecord = CurrentSchema.AllergyRecord
typealias NoteRecord = CurrentSchema.NoteRecord
typealias VetRecord = CurrentSchema.VetRecord
typealias PlanRecord = CurrentSchema.PlanRecord
