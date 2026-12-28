import Domain
import Foundation
import Testing

struct ReminderTests {
    struct Example: Decodable { let about: String, earliest: Day, due: [Day], limit: Int, days: [Day], openApp: Day? }

    static func records(due: [Day?]) -> Records {
        let pets = due.indices.map { Pet(id: UUID(), name: "Pet \($0)", kind: .cat, tint: .sky, added: .distantPast) }
        let items = zip(pets, due).map { TrackedItem(id: UUID(), petID: $0.id, kind: .vaccine, name: "Rabies", firstDue: $1) }
        return Records(pets: pets, items: items, doses: [])
    }

    @Test func sharedExamples() throws {
        for example in try SharedCases.read("reminder-days", as: Example.self) {
            let list = DueList(Self.records(due: example.due), today: example.earliest)
            let plan = ReminderPlan(list, earliest: example.earliest, settings: ReminderSettings(), limit: example.limit)
            #expect(plan.reminders.filter { !$0.isLast }.map(\.day) == example.days, "\(example.about)")
            #expect(plan.reminders.last { $0.isLast }?.day == example.openApp, "\(example.about)")
        }
    }

    @Test func tenPetsWithSixItemsStayWithinTheLimit() {
        let today = Day(2026, 12, 28)
        var records = Records()
        for pet in 0..<10 {
            let owner = Pet(id: UUID(), name: "Pet \(pet)", kind: .dog, tint: .sand, added: .distantPast)
            records.apply([.savePet(owner)] + (0..<6).map {
                .saveItem(TrackedItem(id: UUID(), petID: owner.id, kind: .vaccine, name: "Item \($0)", firstDue: today.adding(days: pet * 31 + $0 * 5 - 20)))
            })
        }
        let plan = ReminderPlan(DueList(records, today: today), earliest: today, settings: ReminderSettings(), limit: 64)
        #expect(plan.reminders.count == 64)
        let all = ReminderPlan(DueList(records, today: today), earliest: today, settings: ReminderSettings(), limit: 10_000)
        #expect(plan.reminders.dropLast() == all.reminders.prefix(63), "the nearest ones are kept")
    }

    /// Whatever the owner does, reminders and due list agree: same items, no archived pet, never over the limit.
    @Test func thousandsOfRandomDays() {
        for seed in 0..<2_000 {
            var random = Seeded(seed), records = Records(), today = Day(2026, 12, 28)
            for _ in 0..<25 {
                records.apply([Self.change(to: records, today: today, using: &random)])
                if Int.random(in: 0..<4, using: &random) == 0 { today = today.adding(days: Int.random(in: 1...40, using: &random)) }
            }
            let list = DueList(records, today: today)
            let plan = ReminderPlan(list, earliest: today, settings: ReminderSettings(), limit: 64)
            let reminded = Set(plan.reminders.flatMap(\.lines).map(\.item.id)), dated = Set(list.entries.filter { $0.next != nil }.map(\.id))
            #expect(reminded.isSubset(of: dated), "seed \(seed)")
            #expect(plan.reminders.count == 64 || reminded == dated, "seed \(seed)")
            #expect(plan.reminders.count <= 64 && plan.reminders.allSatisfy { $0.day >= today }, "seed \(seed)")
            #expect(list.entries.allSatisfy { $0.pet.archived == nil }, "seed \(seed)")
            #expect(list.entries.allSatisfy { $0.next != nil || $0.state == .noDate }, "seed \(seed)")
        }
    }

    static func change(to records: Records, today: Day, using random: inout Seeded) -> Records.Change {
        func day(_ range: ClosedRange<Int>) -> Day { today.adding(days: Int.random(in: range, using: &random)) }
        let pet = records.pets.values.sorted { $0.name < $1.name }.randomElement(using: &random)
        let item = records.items.values.sorted { $0.name < $1.name }.randomElement(using: &random)
        let dose = records.doses.values.sorted { ($0.given, $0.recorded) < ($1.given, $1.recorded) }.randomElement(using: &random)
        let number = Int.random(in: 0..<1_000_000, using: &random)
        switch Int.random(in: 0..<10, using: &random) {
        case 0, 1: return .savePet(Pet(id: UUID(), name: "Pet \(number)", kind: .cat, tint: .rose, added: .distantPast))
        case 2, 3: if let pet { return .saveItem(TrackedItem(id: UUID(), petID: pet.id, kind: .vaccine, name: "Item \(number)", firstDue: Bool.random(using: &random) ? day(-60...90) : nil)) }
        case 4, 5, 6: if let item { return .saveDose(Dose(id: UUID(), itemID: item.id, given: day(-400...0), nextDue: Bool.random(using: &random) ? day(-60...400) : nil, recorded: Date(timeIntervalSince1970: Double(number)))) }
        case 7: if var pet { pet.archived = pet.archived == nil ? today : nil; return .savePet(pet) }
        case 8: if let dose { return .deleteDose(dose.id) }
        default: if let pet, number % 3 == 0 { return .deletePet(pet.id) }
        }
        return .savePet(Pet(id: UUID(), name: "Pet \(number)", kind: .dog, tint: .sky, added: .distantPast))
    }
}
