@testable import Domain
import Foundation
import Testing

/// The proofs in `proofs/` are about the rules as they are written there. This asks the real rules thousands of made-up
/// questions and saves the answers, so that `scripts/check-proofs.sh` can see whether both say the same.
///
/// IDs are small numbers and days are counted from 1 January 1970, because the proofs use plain numbers.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["TAILDUE_PROOF_CASES"] != nil))
struct ProofComparison {
    static let today = Day(2030, 6, 10)

    @Test func saveCases() throws {
        var random = Seeded(20_261_229)
        let cases: [String: Any] = [
            "days": (0..<3000).map { _ in Self.days(&random) },
            "drafts": (0..<3000).map { _ in Self.draft(&random) },
            "homes": (0..<3000).map { Self.home(&random, isQuiet: $0 < 1500) },
            "changes": (0..<400).map { _ in Self.changes(&random) },
            "backups": (0..<800).map { _ in Self.backup(&random) },
            "restores": (0..<800).map { _ in Self.restore(&random) },
        ]
        let path = try #require(ProcessInfo.processInfo.environment["TAILDUE_PROOF_CASES"])
        try JSONSerialization.data(withJSONObject: cases).write(to: URL(filePath: path))
    }

    // MARK: Writing things down

    static func id(_ number: Int) -> UUID { UUID(uuidString: String(format: "00000000-0000-0000-0000-%012X", number))! }
    static func number(_ id: UUID) -> Int { Int(id.uuidString.suffix(12), radix: 16)! }
    static func number(_ day: Day) -> Int { Day(1970, 1, 1).days(until: day) }
    static func parts(_ day: Day) -> [Int] { [day.year, day.month, day.day] }
    static func orNull(_ value: Any?) -> Any { value ?? NSNull() }
    static func text(_ number: Int?) -> String { number.map(String.init) ?? "-" }

    static func text(_ state: DueState) -> String {
        switch state {
        case .soon(let days): "soon \(days)"
        case .overdue(let days): "overdue \(days)"
        case .booked(let day, let days): "booked \(number(day)) \(days)"
        case .noDate, .later, .today: "\(state)"
        }
    }

    static func text(_ reason: PlannedReminder.Reason) -> String {
        switch reason {
        case .ahead(let days): "ahead \(days)"
        case .unanswered(let day): "unanswered \(number(day))"
        default: "\(reason)"
        }
    }

    // MARK: Days and drafts

    static func days(_ random: inout Seeded) -> [String: Any] {
        func any() -> Day {
            let year = Int.random(in: Bool.random(using: &random) ? 1...9999 : 1960...2100, using: &random), month = Int.random(in: 1...12, using: &random)
            return Day(year, month, Int.random(in: 1...Day.length(ofMonth: month, year: year), using: &random))
        }
        let a = any(), b = any(), plus = Int.random(in: -4000...4000, using: &random), months = Int.random(in: -40...40, using: &random)
        return ["a": parts(a), "b": parts(b), "plus": plus, "months": months,
                "says": "\(a.days(until: b)) \(a < b) \(a.adding(days: plus).iso) \(a.adding(months: months).iso)"]
    }

    static func draft(_ random: inout Seeded) -> [String: Any] {
        func near() -> Day { today.adding(days: Int.random(in: -50...50, using: &random)) }
        func maybe() -> Day? { Int.random(in: 0..<4, using: &random) == 0 ? nil : near() }
        let quick = Int.random(in: 0..<10, using: &random), picked = maybe(), newest = maybe(), kind = Int.random(in: 0..<7, using: &random), day = maybe()
        let next: DoseDraft.Next? = quick < 8 ? DoseDraft.Next.quick[quick] : quick == 8 ? nil : .picked(picked)
        let when: DoseDraft.When? = kind == 0 ? nil : kind == 1 ? .notYet(due: day) : kind == 2 ? .today(today) : .picked(day)
        let draft = DoseDraft(when: when, next: next)
        let says = [draft.given?.iso, draft.nextDue?.iso, draft.missingWhen(today: today).map { "\($0)" }, draft.missingNext(today: today, newest: newest).map { "\($0)" }]
        return ["today": parts(today), "when": kind, "day": orNull(day.map(parts)), "next": quick, "picked": orNull(picked.map(parts)), "newest": orNull(newest.map(parts)),
                "says": says.map { $0 ?? "-" }.joined(separator: " ")]
    }

    // MARK: Homes

    /// In a quiet home nothing is booked, archived or long overdue, because otherwise hardly any pets could share a trip.
    static func home(_ random: inout Seeded, isQuiet: Bool) -> [String: Any] {
        var records = Records(), next = 100
        func roll(_ sides: Int) -> Int { Int.random(in: 0..<sides, using: &random) }
        func new() -> UUID { next += 1; return id(next) }
        func near(_ range: ClosedRange<Int>) -> Day { today.adding(days: Int.random(in: range, using: &random)) }
        let vets = [id(1), id(2)]
        records.apply(vets.map { .saveVet(Vet(id: $0, name: "Vet")) })
        for _ in 0...roll(4) {
            let usual = [nil, vets[0], vets[0], vets[1]][roll(4)]
            let pet = Pet(id: new(), name: ["Ami", "Bela", "Chiku"][roll(3)], kind: .cat, tint: .sky, archived: roll(5) == 0 && !isQuiet ? today : nil, added: Date(timeIntervalSince1970: 0), vets: Set(vets), usualVet: usual)
            records.apply([.savePet(pet)])
            for _ in 0..<roll(4) {
                let kind: TrackedItem.Kind = [.vaccine, .vaccine, .deworming, .tickAndFlea, .licence][roll(5)]
                let item = TrackedItem(id: new(), petID: pet.id, kind: kind, name: "", firstDue: roll(3) == 0 ? nil : near(isQuiet ? 10...50 : -60...60))
                records.apply([.saveItem(item)])
                for _ in 0..<roll(4) {
                    let dose = Dose(id: new(), itemID: item.id, given: near(-6 ... -1), nextDue: roll(4) == 0 ? nil : near(isQuiet ? 10...50 : -60...60), recorded: Date(timeIntervalSince1970: Double(roll(3))))
                    records.apply([.saveDose(dose)])
                }
                if roll(3) == 0 && !isQuiet {
                    let after = roll(5) == 0 ? id(99) : records.doses(of: item.id).first?.id
                    records.apply([.savePlan(VisitPlan(itemID: item.id, after: after, booked: roll(3) == 0 ? nil : near(-20...40), again: roll(2) == 0 ? nil : near(-20...40)))])
                }
            }
        }
        var settings = ReminderSettings()
        var chosen: [[Int]] = []
        for _ in 0..<roll(3) {
            let days = [7, 14, 21, 30, 10][roll(5)], day = near(-20...0)
            settings.choose(lead: days, today: day)
            chosen.append([days, number(day)])
        }
        let earliest = today.adding(days: roll(2)), limit = [64, 64, 5, 1, 0][roll(5)], within = [nil, 7, 14, 30][roll(4)]
        let list = DueList(records, today: today), plan = ReminderPlan(list, earliest: earliest, settings: settings, limit: limit)
        let entries = list.entries.map { "\(number($0.item.id)) \(text($0.next.map(number))) \(text($0.state)) \(text($0.unanswered.map(number))) \($0.isUrgent)" }
        let reminders = plan.reminders.map { one in "\(number(one.day)): " + one.lines.map { "\(number($0.item.id)) \(text($0.reason))" }.joined(separator: ", ") }
        let trip = list.sharedTrip(records, today: today, within: within).map { trip in
            "\(number(trip.first)) \(number(trip.last)) \(text(trip.vet.map { number($0.id) })) " + trip.entries.map { "\(number($0.item.id))" }.joined(separator: " ")
        }
        return ["records": tables(records), "today": number(today), "earliest": number(earliest), "limit": limit, "chosen": chosen, "within": orNull(within),
                "says": [entries.joined(separator: " | "), "waiting " + list.waiting.map { "\(number($0.id))" }.sorted().joined(separator: " "),
                         reminders.joined(separator: " | "), trip ?? "no trip"].joined(separator: "\n")]
    }

    /// Every table, in the order of the IDs.
    static func tables(_ records: Records) -> [String: Any] {
        [
            "vets": records.vets.keys.map(number).sorted(),
            "pets": records.pets.values.sorted { number($0.id) < number($1.id) }.map(row),
            "items": records.items.values.sorted { number($0.id) < number($1.id) }.map(row),
            "doses": records.doses.values.sorted { number($0.id) < number($1.id) }.map(row),
            "plans": records.plans.values.sorted { number($0.itemID) < number($1.itemID) }.map(row),
            "booklet": records.booklet.values.map { [number($0.id), number($0.petID)] }.sorted { $0[0] < $1[0] },
            "weights": records.weights.values.map { [number($0.id), number($0.petID)] }.sorted { $0[0] < $1[0] },
            "allergies": records.allergies.values.map { [number($0.id), number($0.petID)] }.sorted { $0[0] < $1[0] },
            "notes": records.notes.values.map { [number($0.id), number($0.petID)] }.sorted { $0[0] < $1[0] },
        ]
    }

    static func row(_ pet: Pet) -> [Any] {
        [number(pet.id), pet.name, orNull(pet.archived.map(number)), pet.vets.map(number).sorted(), orNull(pet.usualVet.map(number))]
    }

    static func row(_ item: TrackedItem) -> [Any] { [number(item.id), number(item.petID), item.kind.rawValue, orNull(item.firstDue.map(number))] }

    static func row(_ dose: Dose) -> [Any] {
        [number(dose.id), number(dose.itemID), number(dose.given), orNull(dose.nextDue.map(number)), Int(dose.recorded.timeIntervalSince1970), orNull(dose.photo.map(number))]
    }

    static func row(_ plan: VisitPlan) -> [Any] { [number(plan.itemID), orNull(plan.after.map(number)), orNull(plan.booked.map(number)), orNull(plan.again.map(number))] }

    // MARK: Changes

    /// Few IDs, so that most changes meet something that is already there. Items and photos keep their pet, as in the app.
    static func changes(_ random: inout Seeded) -> [String: Any] {
        func roll(_ sides: Int) -> Int { Int.random(in: 0..<sides, using: &random) }
        var records = Records(), steps: [[Any]] = []
        let at = Date(timeIntervalSince1970: 0)
        for _ in 0..<30 {
            let pet = roll(3), one = roll(6), same = id(one % 3)
            let change: (Records.Change, [Any]) = switch roll(24) {
            case 0...2:
                { let it = Pet(id: id(pet), name: "", kind: .cat, tint: .sky, added: at, vets: Set((0..<roll(4)).map(id)), usualVet: roll(2) == 0 ? nil : id(roll(4))); return (.savePet(it), ["savePet", row(it)]) }()
            case 3: (.deletePet(id(pet)), ["deletePet", pet])
            case 4...7: { let it = TrackedItem(id: id(one), petID: same, kind: .vaccine, name: ""); return (.saveItem(it), ["saveItem", row(it)]) }()
            case 8: (.deleteItem(id(one)), ["deleteItem", one])
            case 9...11: { let it = Dose(id: id(roll(9)), itemID: id(one), given: today, nextDue: nil, recorded: at, photo: roll(3) == 0 ? nil : id(roll(6))); return (.saveDose(it), ["saveDose", row(it)]) }()
            case 12: (.deleteDose(id(one)), ["deleteDose", one])
            case 13, 14: (.savePhoto(BookletPhoto(id: id(one), petID: same, added: at)), ["savePhoto", [one, one % 3]])
            case 15: (.deletePhoto(id(one)), ["deletePhoto", one])
            case 16: (.saveWeight(Weight(id: id(one), petID: same, day: today, grams: 1, recorded: at)), ["saveWeight", [one, one % 3]])
            case 17: (.saveAllergy(Allergy(id: id(one), petID: same, added: at)), ["saveAllergy", [one, one % 3]])
            case 18: (.saveNote(PetNote(id: id(one), petID: same, day: today, recorded: at)), ["saveNote", [one, one % 3]])
            case 19, 20: (.saveVet(Vet(id: id(roll(1) + pet))), ["saveVet", pet])
            case 21: (.deleteVet(id(pet)), ["deleteVet", pet])
            case 22: { let it = VisitPlan(itemID: id(one), after: nil); return (.savePlan(it), ["savePlan", row(it)]) }()
            default: [(.deletePlan(item: id(one)), ["deletePlan", one]), (.deleteWeight(id(one)), ["deleteWeight", one]), (.deleteAllergy(id(one)), ["deleteAllergy", one]), (.deleteNote(id(one)), ["deleteNote", one])][roll(4)]
            }
            records.apply([change.0])
            steps.append(change.1)
        }
        return ["steps": steps, "result": tables(records)]
    }
}
