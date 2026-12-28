import Foundation

/// The records part of a backup, which Android will read too. It is described in `shared/backups/README.md`.
///
/// It has its own names, so renaming something in the app never makes old backups unreadable. A new field must be optional here.
/// Raise `version` only when an older app would misunderstand the file.
struct BackupLayout: Codable {
    static let format = "TailDue backup"
    static let version = 1

    struct Header: Decodable { let format: String, version: Int }

    struct PetRow: Codable {
        let id: UUID, name: String, animal: Pet.Kind, colour: String, photo: UUID?, archived: Day?, added: Moment, items: [ItemRow]
    }
    struct ItemRow: Codable {
        let id: UUID, kind: TrackedItem.Kind, name: String, firstDue: Day?, doses: [DoseRow]
    }
    struct DoseRow: Codable {
        let id: UUID, given: Day, nextDue: Day?, recorded: Moment
    }

    /// Whole milliseconds since 1970, which every phone reads back as exactly the same moment.
    struct Moment: Codable {
        let date: Date

        init(_ date: Date) { self.date = date }

        init(from decoder: any Decoder) throws { date = Date(timeIntervalSince1970: Double(try decoder.singleValueContainer().decode(Int64.self)) / 1000) }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode(Int64((date.timeIntervalSince1970 * 1000).rounded()))
        }
    }

    let format: String, version: Int, made: Moment, pets: [PetRow]

    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
        return encoder
    }

    /// Always in the same order, so the same records always give the same file.
    static func pets(of records: Records) -> [PetRow] {
        records.pets.values.sorted { ($0.added, $0.id.uuidString) < ($1.added, $1.id.uuidString) }.map { pet in
            PetRow(id: pet.id, name: pet.name, animal: pet.kind, colour: pet.tint.text, photo: pet.photo, archived: pet.archived, added: Moment(pet.added),
                   items: records.items(of: pet.id).map { item in
                       ItemRow(id: item.id, kind: item.kind, name: item.name, firstDue: item.firstDue,
                               doses: records.doses(of: item.id).map { DoseRow(id: $0.id, given: $0.given, nextDue: $0.nextDue, recorded: Moment($0.recorded)) })
                   })
        }
    }
}

extension Backup {
    /// Reads and checks the whole file. Anything wrong with it is found here, before a restore changes anything.
    public init(file: Data) throws(Problem) {
        let decoder = JSONDecoder()
        guard let header = try? decoder.decode(BackupLayout.Header.self, from: file) else {
            // A file that was cut off is still ours, and an older copy may be fine.
            throw file.range(of: Data("\"\(BackupLayout.format)\"".utf8)) == nil ? .notABackup : .damaged
        }
        guard header.format == BackupLayout.format else { throw .notABackup }
        guard header.version <= BackupLayout.version else { throw .tooNew }
        guard let layout = try? decoder.decode(BackupLayout.self, from: file) else { throw .damaged }

        var pets: [Pet] = [], items: [TrackedItem] = [], doses: [Dose] = []
        for pet in layout.pets {
            guard let tint = PetTint(text: pet.colour) else { throw .damaged }
            pets.append(Pet(id: pet.id, name: pet.name, kind: pet.animal, tint: tint, photo: pet.photo, archived: pet.archived, added: pet.added.date))
            for item in pet.items {
                items.append(TrackedItem(id: item.id, petID: pet.id, kind: item.kind, name: item.name, firstDue: item.firstDue))
                doses += item.doses.map { Dose(id: $0.id, itemID: item.id, given: $0.given, nextDue: $0.nextDue, recorded: $0.recorded.date) }
            }
        }
        let records = Records(pets: pets, items: items, doses: doses)
        // The app never saves an empty copy, and restoring one would only delete. Something listed twice would silently lose one of the two.
        guard !pets.isEmpty, records.pets.count == pets.count, records.items.count == items.count, records.doses.count == doses.count else { throw .damaged }
        self.init(of: records, made: layout.made.date)
    }

    /// The file, already read back once. A backup that cannot be restored must not look like one.
    public func file() throws(Problem) -> Data {
        let layout = BackupLayout(format: BackupLayout.format, version: BackupLayout.version, made: BackupLayout.Moment(made), pets: BackupLayout.pets(of: records))
        guard let file = try? BackupLayout.encoder.encode(layout), try Backup(file: file).records.fingerprint == records.fingerprint else { throw .damaged }
        return file
    }
}
