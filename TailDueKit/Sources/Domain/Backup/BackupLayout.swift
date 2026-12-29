import Foundation

/// The records part of a backup, which Android will read too. It is described in `shared/backups/README.md`.
///
/// It has its own names, so renaming something in the app never makes old backups unreadable. A new field must be optional here.
/// Raise `version` only when an older app would misunderstand the file.
struct BackupLayout: Codable {
    static let format = "TailDue backup"
    /// 2 added the booklet photos. 3 added vets, booked visits and "remind me later". 4 added weights. 5 added a pet's details, allergies and notes. 6 added the city licence.
    /// 7 added the batch number and the product name of a dose.
    static let version = 7

    struct Header: Decodable { let format: String, version: Int }

    struct PetRow: Codable {
        let id: UUID, name: String, animal: Pet.Kind, colour: String, photo: UUID?, archived: Day?, added: Moment, items: [ItemRow], booklet: [PhotoRow]?, weights: [WeightRow]?, vets: [UUID]?, usualVet: UUID?
        let breed: String?, sex: Pet.Sex?, born: Birth?, microchip: String?, allergies: [AllergyRow]?, notes: [NoteRow]?
    }
    struct ItemRow: Codable {
        let id: UUID, kind: TrackedItem.Kind, name: String, firstDue: Day?, doses: [DoseRow], visit: VisitRow?
    }
    struct DoseRow: Codable {
        let id: UUID, given: Day, nextDue: Day?, recorded: Moment, photo: UUID?, vet: String?, product: String?, batch: String?
    }
    struct PhotoRow: Codable {
        let id: UUID, added: Moment, done: Bool
    }
    struct WeightRow: Codable {
        let id: UUID, day: Day, grams: Int, recorded: Moment
    }
    struct AllergyRow: Codable {
        let id: UUID, to: String, happened: String?, level: Allergy.Level?, added: Moment
    }
    struct NoteRow: Codable {
        let id: UUID, day: Day, text: String, recorded: Moment
    }
    struct VisitRow: Codable {
        let after: UUID?, booked: Day?, remind: Day?
    }
    struct VetRow: Codable {
        struct PhoneRow: Codable { let number: String, label: String?, mobile: Bool? }
        let id: UUID, name: String?, clinic: String?, phones: [PhoneRow], addresses: [String], email: String?, note: String?, copied: Day?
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

    let format: String, version: Int, made: Moment, pets: [PetRow], vets: [VetRow]?

    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
        return encoder
    }

    /// Always in the same order, so the same records always give the same file.
    static func pets(of records: Records) -> [PetRow] {
        records.pets.values.sorted { ($0.added, $0.id.uuidString) < ($1.added, $1.id.uuidString) }.map { pet in
            let booklet = records.booklet(of: pet.id).map { PhotoRow(id: $0.id, added: Moment($0.added), done: $0.isDone) }
            let weights = records.weights(of: pet.id).map { WeightRow(id: $0.id, day: $0.day, grams: $0.grams, recorded: Moment($0.recorded)) }
            let vets = pet.vets.sorted { $0.uuidString < $1.uuidString }
            let allergies = records.allergies(of: pet.id).map { AllergyRow(id: $0.id, to: $0.what, happened: given($0.happened), level: $0.level, added: Moment($0.added)) }
            let notes = records.notes(of: pet.id).map { NoteRow(id: $0.id, day: $0.day, text: $0.text, recorded: Moment($0.recorded)) }
            return PetRow(id: pet.id, name: pet.name, animal: pet.kind, colour: pet.tint.text, photo: pet.photo, archived: pet.archived, added: Moment(pet.added),
                          items: records.items(of: pet.id).map { row(of: $0, in: records) }, booklet: booklet.isEmpty ? nil : booklet, weights: weights.isEmpty ? nil : weights, vets: vets.isEmpty ? nil : vets, usualVet: pet.usualVet,
                          breed: given(pet.breed), sex: pet.sex, born: pet.birth, microchip: given(pet.chip), allergies: allergies.isEmpty ? nil : allergies, notes: notes.isEmpty ? nil : notes)
        }
    }

    private static func row(of item: TrackedItem, in records: Records) -> ItemRow {
        ItemRow(id: item.id, kind: item.kind, name: item.name, firstDue: item.firstDue,
                doses: records.doses(of: item.id).map { DoseRow(id: $0.id, given: $0.given, nextDue: $0.nextDue, recorded: Moment($0.recorded), photo: $0.photo, vet: $0.vet, product: given($0.smallPrint.product), batch: given($0.smallPrint.batch)) },
                visit: records.plans[item.id].map { VisitRow(after: $0.after, booked: $0.booked, remind: $0.again) })
    }

    static func vets(of records: Records) -> [VetRow]? {
        let rows = records.vets.values.sorted { $0.id.uuidString < $1.id.uuidString }.map { vet in
            VetRow(id: vet.id, name: given(vet.name), clinic: given(vet.clinic), phones: vet.phones.map { .init(number: $0.number, label: given($0.label), mobile: $0.isMobile ? true : nil) },
                   addresses: vet.addresses, email: given(vet.email), note: given(vet.note), copied: vet.copied)
        }
        return rows.isEmpty ? nil : rows
    }

    private static func given(_ text: String) -> String? { text.isEmpty ? nil : text }

    /// The lowest version that knows everything in these records. An older app would drop the rest without a word.
    static func version(for records: Records) -> Int {
        if records.doses.values.contains(where: { !$0.smallPrint.isEmpty }) { return 7 }
        if records.items.values.contains(where: \.isLicence) { return 6 }
        if !records.allergies.isEmpty || !records.notes.isEmpty || records.pets.values.contains(where: { !$0.breed.isEmpty || $0.sex != nil || $0.birth != nil || !$0.chip.isEmpty }) { return 5 }
        if !records.weights.isEmpty { return 4 }
        if !records.vets.isEmpty || !records.plans.isEmpty || records.doses.values.contains(where: { $0.vet != nil }) { return 3 }
        return records.booklet.isEmpty ? 1 : 2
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

        var pets: [Pet] = [], items: [TrackedItem] = [], doses: [Dose] = [], booklet: [BookletPhoto] = [], weights: [Weight] = [], allergies: [Allergy] = [], notes: [PetNote] = [], plans: [VisitPlan] = []
        let vets = (layout.vets ?? []).map { row in
            Vet(id: row.id, name: row.name ?? "", clinic: row.clinic ?? "", phones: row.phones.map { Vet.Phone($0.number, label: $0.label ?? "", isMobile: $0.mobile ?? false) },
                addresses: row.addresses, email: row.email ?? "", note: row.note ?? "", copied: row.copied)
        }
        for pet in layout.pets {
            guard let tint = PetTint(text: pet.colour) else { throw .damaged }
            pets.append(Pet(id: pet.id, name: pet.name, kind: pet.animal, tint: tint, photo: pet.photo, archived: pet.archived, added: pet.added.date, vets: Set(pet.vets ?? []), usualVet: pet.usualVet,
                            breed: pet.breed ?? "", sex: pet.sex, birth: pet.born, chip: pet.microchip ?? ""))
            booklet += (pet.booklet ?? []).map { BookletPhoto(id: $0.id, petID: pet.id, added: $0.added.date, isDone: $0.done) }
            weights += (pet.weights ?? []).map { Weight(id: $0.id, petID: pet.id, day: $0.day, grams: $0.grams, recorded: $0.recorded.date) }
            allergies += (pet.allergies ?? []).map { Allergy(id: $0.id, petID: pet.id, what: $0.to, happened: $0.happened ?? "", level: $0.level, added: $0.added.date) }
            notes += (pet.notes ?? []).map { PetNote(id: $0.id, petID: pet.id, day: $0.day, text: $0.text, recorded: $0.recorded.date) }
            for item in pet.items {
                items.append(TrackedItem(id: item.id, petID: pet.id, kind: item.kind, name: item.name, firstDue: item.firstDue))
                doses += item.doses.map { Dose(id: $0.id, itemID: item.id, given: $0.given, nextDue: $0.nextDue, recorded: $0.recorded.date, photo: $0.photo, vet: $0.vet, smallPrint: SmallPrint(product: $0.product ?? "", batch: $0.batch ?? "")) }
                if let visit = item.visit { plans.append(VisitPlan(itemID: item.id, after: visit.after, booked: visit.booked, again: visit.remind)) }
            }
        }
        let records = Records(pets: pets, items: items, doses: doses, booklet: booklet, weights: weights, allergies: allergies, notes: notes, vets: vets, plans: plans)
        // The app never saves an empty copy, and restoring one would only delete. Something listed twice would silently lose one of the two.
        guard !pets.isEmpty, records.pets.count == pets.count, records.items.count == items.count, records.doses.count == doses.count, records.booklet.count == booklet.count, records.weights.count == weights.count, records.allergies.count == allergies.count, records.notes.count == notes.count, records.vets.count == vets.count else { throw .damaged }
        guard weights.allSatisfy({ Weight.possible.contains($0.grams) }) else { throw .damaged }
        // A dose that points at a photo of nobody would lose it without a word, and a pet its vet.
        guard doses.allSatisfy({ records.doses[$0.id] == $0 }), pets.allSatisfy({ records.pets[$0.id] == $0 }) else { throw .damaged }
        self.init(of: records, made: layout.made.date)
    }

    /// The file, already read back once. A backup that cannot be restored must not look like one.
    public func file() throws(Problem) -> Data {
        let layout = BackupLayout(format: BackupLayout.format, version: BackupLayout.version(for: records), made: BackupLayout.Moment(made), pets: BackupLayout.pets(of: records), vets: BackupLayout.vets(of: records))
        guard let file = try? BackupLayout.encoder.encode(layout), try Backup(file: file).records.fingerprint == records.fingerprint else { throw .damaged }
        return file
    }
}
