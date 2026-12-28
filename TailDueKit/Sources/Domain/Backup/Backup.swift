import Foundation

/// A copy of everything the owner recorded, and when it was made. Photos travel beside it as files.
public struct Backup: Equatable, Sendable {
    public enum Problem: Error, Equatable, Sendable { case notABackup, tooNew, damaged }

    public let made: Date
    public let records: Records

    public init(of records: Records, made: Date) { (self.records, self.made) = (records, made) }

    public var photos: Set<UUID> { records.photos }
}

extension Records {
    public var isEmpty: Bool { pets.isEmpty }

    /// Every photo file that is in use: of the pets and of their booklets.
    public var photos: Set<UUID> { Set(pets.values.compactMap(\.photo)).union(booklet.keys) }

    /// Changes whenever anything in the records does. It is worked out from the records themselves, so it cannot miss a change the way a counter can.
    public var fingerprint: String {
        let pets = (try? BackupLayout.encoder.encode(BackupLayout.pets(of: self))) ?? Data()
        let content = pets + (BackupLayout.vets(of: self).flatMap { try? BackupLayout.encoder.encode($0) } ?? Data())
        // FNV-1a. It only has to notice a change, not resist anybody.
        let sum = content.reduce(0xCBF2_9CE4_8422_2325 as UInt64) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 }
        return String(sum, radix: 16)
    }
}
