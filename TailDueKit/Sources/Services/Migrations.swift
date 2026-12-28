import SwiftData

enum Migrations: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self, SchemaV3.self, SchemaV4.self] }
    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self), .lightweight(fromVersion: SchemaV2.self, toVersion: SchemaV3.self),
         .lightweight(fromVersion: SchemaV3.self, toVersion: SchemaV4.self)]
    }
}

/// The version the app works with.
typealias CurrentSchema = SchemaV4
typealias PetRecord = CurrentSchema.PetRecord
typealias ItemRecord = CurrentSchema.ItemRecord
typealias DoseRecord = CurrentSchema.DoseRecord
typealias PhotoRecord = CurrentSchema.PhotoRecord
typealias VetRecord = CurrentSchema.VetRecord
typealias PlanRecord = CurrentSchema.PlanRecord
