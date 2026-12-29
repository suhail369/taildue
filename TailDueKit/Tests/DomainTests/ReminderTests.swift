import Domain
import Foundation
import Testing

struct ReminderTests {
    struct Example: Decodable { let about: String, earliest: Day, due: [Day], limit: Int, lead: Int?, leadSince: Day?, days: [Day], openApp: Day? }

    struct Visit: Decodable { let about: String, earliest: Day, due: Day?, booked: Day?, again: Day?, days: [[String]] }

    @Test func sharedExamplesOfVisits() throws {
        for example in try SharedCases.read("visit-reminders", as: Visit.self) {
            var records = Self.records(due: [example.due])
            records.apply(records.items.keys.map { .savePlan(VisitPlan(itemID: $0, after: nil, booked: example.booked, again: example.again)) })
            let plan = ReminderPlan(DueList(records, today: example.earliest), earliest: example.earliest, settings: ReminderSettings(), limit: 64)
            let days = plan.reminders.filter { !$0.isLast }.map { reminder in
                let word = switch reminder.lines[0].reason {
                case .ahead: "ahead"
                case .unanswered: "unanswered"
                case let reason: "\(reason)"
                }
                return [reminder.day.iso, word]
            }
            #expect(days == example.days, "\(example.about)")
        }
    }

    static func records(due: [Day?]) -> Records {
        let pets = due.indices.map { Pet(id: UUID(), name: "Pet \($0)", kind: .cat, tint: .sky, added: .distantPast) }
        let items = zip(pets, due).map { TrackedItem(id: UUID(), petID: $0.id, kind: .vaccine, name: "Rabies", firstDue: $1) }
        return Records(pets: pets, items: items, doses: [])
    }

    @Test func aVisitPromisesOnlyRemindersThatStillCome() {
        let today = Day(2026, 12, 28), tomorrow = today.adding(days: 1), later = today.adding(days: 2)
        #expect(ReminderPlan.days(ofVisit: today, earliest: tomorrow) == [])
        #expect(ReminderPlan.days(ofVisit: today, earliest: today) == [today])
        #expect(ReminderPlan.days(ofVisit: tomorrow, earliest: tomorrow) == [tomorrow])
        #expect(ReminderPlan.days(ofVisit: later, earliest: tomorrow) == [tomorrow, later])
    }

    @Test func sharedExamples() throws {
        for example in try SharedCases.read("reminder-days", as: Example.self) {
            let list = DueList(Self.records(due: example.due), today: example.earliest)
            var settings = ReminderSettings()
            // The day before `leadSince` is the day of the change.
            if let lead = example.lead { settings.choose(lead: lead, today: (example.leadSince ?? example.earliest).adding(days: -1)) }
            let plan = ReminderPlan(list, earliest: example.earliest, settings: settings, limit: example.limit)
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

    /// "Given" and "Booked for…" make no sense for a licence, and "Record renewal" none for a vaccine.
    @Test func everyButtonFitsSomethingOnItsReminder() {
        let pet = Pet(id: UUID(), name: "Loki", kind: .cat, tint: .sand, added: .distantPast), day = Day(2026, 12, 28)
        let rabies = TrackedItem(id: UUID(), petID: pet.id, kind: .vaccine, name: "Rabies", firstDue: day), licence = TrackedItem(id: UUID(), petID: pet.id, kind: .licence, name: "", firstDue: day)
        for (items, buttons) in [([rabies], ReminderReply.Buttons.dose), ([licence], .licence), ([rabies, licence], .dose)] {
            let plan = ReminderPlan(DueList(Records(pets: [pet], items: items, doses: []), today: day), earliest: day, settings: ReminderSettings(), limit: 64)
            #expect(plan.reminders.first?.lines.count == items.count && plan.reminders.first?.buttons == buttons && plan.reminders.last?.buttons == .dose)
            #expect(buttons.actions.allSatisfy { items.contains(where: $0.fits) })
        }
        #expect(ReminderReply.Action.open.fits(licence) && ReminderReply.Action.inAWeek.fits(licence) && !ReminderReply.Action.renewed.fits(rabies))
    }

    /// Every visit in the next days, with every "remind me later" and with dates before, on and after it.
    @Test func morningOfAVisitAlwaysRings() {
        let today = Day(2026, 12, 28)
        let pet = Pet(id: UUID(), name: "Moti", kind: .dog, tint: .sky, added: .distantPast)
        for due in [nil] + (-20...20).map({ Optional(today.adding(days: $0)) }) {
            let item = TrackedItem(id: UUID(), petID: pet.id, kind: .vaccine, name: "Rabies", firstDue: due)
            for visit in (0...10).map({ today.adding(days: $0) }) {
                for again in [nil] + (1...14).map({ Optional(today.adding(days: $0)) }) {
                    var records = Records()
                    records.apply([.savePet(pet), .saveItem(item), .savePlan(VisitPlan(itemID: item.id, after: nil, booked: visit, again: again))])
                    let plan = ReminderPlan(DueList(records, today: today), earliest: today, settings: ReminderSettings(), limit: 64)
                    let morning = plan.reminders.first { $0.day == visit }?.lines.map(\.reason)
                    #expect(morning == [.visitToday], "due \(due?.iso ?? "never"), visit \(visit.iso), again \(again?.iso ?? "never")")
                }
            }
        }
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
            var settings = ReminderSettings()
            settings.choose(lead: ReminderSettings.leads.randomElement(using: &random)!, today: today.adding(days: -Int.random(in: 0...30, using: &random)))
            let plan = ReminderPlan(list, earliest: today, settings: settings, limit: 64)
            let reminded = Set(plan.reminders.flatMap(\.lines).map(\.item.id))
            let dated = Set(list.entries.filter { $0.next != nil || $0.plan?.booked != nil || $0.plan?.again.map { $0 >= today } == true }.map(\.id))
            #expect(reminded.isSubset(of: dated), "seed \(seed)")
            #expect(plan.reminders.count == 64 || reminded == dated, "seed \(seed)")
            #expect(plan.reminders.count <= 64 && plan.reminders.allSatisfy { $0.day >= today }, "seed \(seed)")
            #expect(list.entries.allSatisfy { $0.pet.archived == nil }, "seed \(seed)")
            #expect(list.entries.allSatisfy { $0.next != nil || $0.state == .noDate || $0.plan?.booked != nil }, "seed \(seed)")
            #expect(Set(plan.reminders.map(\.day)).count == plan.reminders.count, "seed \(seed)")
            #expect(records.pets.values.allSatisfy { $0.vets.isSubset(of: records.vets.keys) && ($0.usualVet == nil || $0.vets.contains($0.usualVet!)) }, "seed \(seed)")
            for entry in list.entries {
                let days = plan.reminders.filter { $0.lines.contains { $0.item.id == entry.id } }.map(\.day)
                if let booked = entry.plan?.booked, booked >= today { #expect(days.allSatisfy { $0 >= booked.adding(days: -1) }, "seed \(seed): quiet until the visit") }
                if let again = entry.plan?.again, entry.plan?.booked == nil { #expect(days.allSatisfy { $0 >= again }, "seed \(seed): quiet until then") }
            }
        }
    }

    static func change(to records: Records, today: Day, using random: inout Seeded) -> Records.Change {
        func day(_ range: ClosedRange<Int>) -> Day { today.adding(days: Int.random(in: range, using: &random)) }
        let pet = records.pets.values.sorted { $0.name < $1.name }.randomElement(using: &random)
        let item = records.items.values.sorted { $0.name < $1.name }.randomElement(using: &random)
        let dose = records.doses.values.sorted { ($0.given, $0.recorded) < ($1.given, $1.recorded) }.randomElement(using: &random)
        let number = Int.random(in: 0..<1_000_000, using: &random)
        let vet = records.vets.values.sorted { $0.name < $1.name }.randomElement(using: &random)
        switch Int.random(in: 0..<17, using: &random) {
        case 0, 1: return .savePet(Pet(id: UUID(), name: "Pet \(number)", kind: .cat, tint: .rose, added: .distantPast))
        case 2, 3: if let pet { return .saveItem(TrackedItem(id: UUID(), petID: pet.id, kind: number % 5 == 0 ? .licence : .vaccine, name: "Item \(number)", firstDue: Bool.random(using: &random) ? day(-60...90) : nil)) }
        case 4, 5, 6: if let item { return .saveDose(Dose(id: UUID(), itemID: item.id, given: day(-400...0), nextDue: Bool.random(using: &random) ? day(-60...400) : nil, recorded: Date(timeIntervalSince1970: Double(number)), smallPrint: number % 4 == 0 ? SmallPrint(batch: "\(number)") : SmallPrint())) }
        case 7: if var pet { pet.archived = pet.archived == nil ? today : nil; return .savePet(pet) }
        case 8: if let dose { return .deleteDose(dose.id) }
        case 9: if let item { return records.booking(item.id, on: Int.random(in: 0..<5, using: &random) == 0 ? nil : day(0...40)) }
        case 10: if let item { return records.reminding(item.id, on: today.adding(days: Bool.random(using: &random) ? 1 : 7)) }
        case 11: return .saveVet(Vet(id: UUID(), name: "Vet \(number)"))
        case 12: if let vet, let pet { return records.linking(vet.id, to: [pet.id]).first ?? .saveVet(vet) }
        case 13: if let vet { return .deleteVet(vet.id) }
        case 14: if let pet { return .saveWeight(Weight(id: UUID(), petID: pet.id, day: day(-400...0), grams: number + 1, recorded: Date(timeIntervalSince1970: Double(number)))) }
        case 15: if let weight = records.weights.values.min(by: { $0.recorded < $1.recorded }) { return .deleteWeight(weight.id) }
        default: if let pet, number % 3 == 0 { return .deletePet(pet.id) }
        }
        return .savePet(Pet(id: UUID(), name: "Pet \(number)", kind: .dog, tint: .sky, added: .distantPast))
    }
}
