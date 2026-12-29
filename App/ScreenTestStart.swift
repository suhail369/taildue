#if SCREEN_TESTS
import Domain
import Foundation
import Services

/// The start that a screen test asks for: empty, or with made-up pets, and always on the same day.
/// It exists only in the build for screen tests. That build has an app ID of its own, so it shares nothing with the real app.
enum ScreenTestStart {
    /// A Monday. Texts such as "Due in 2 days" are then the same in every run.
    static let today = Day(2030, 6, 10)

    private static let start = UserDefaults.standard.string(forKey: "start")

    /// The time of day stays the real one, so something recorded after a restart is always later than before it.
    static let now: @Sendable () -> Date = {
        let real = Date(), days = Day(real, in: .autoupdatingCurrent).days(until: today)
        let ahead = Calendar(identifier: .gregorian).date(byAdding: .day, value: days, to: real)!.timeIntervalSince(real)
        return { Date().addingTimeInterval(ahead) }
    }()

    /// Without a start, the app opens with what the test did before.
    static func clear() {
        guard start != nil else { return }
        let own = Bundle.main.bundleIdentifier ?? ""
        // The second lock. The first is the app ID in the project file, and a slip there would cost somebody their records.
        precondition(own.hasSuffix(".screens"), "Only the app for screen tests may be emptied")
        UserDefaults.standard.removePersistentDomain(forName: own)
        for file in (try? FileManager.default.contentsOfDirectory(at: .applicationSupportDirectory, includingPropertiesForKeys: nil)) ?? [] {
            try? FileManager.default.removeItem(at: file)
        }
    }

    static func fill(_ store: any RecordStore, _ backups: PhoneBackups) async throws {
        if start == "crowd" { return try await store.save(crowd) }
        guard start == "family" || start == "restored" else { return }
        try await store.save(family)
        guard start == "restored" else { return }
        let moti = Records(pets: [Pet(id: UUID(), name: "Moti", kind: .dog, tint: .sand, added: now())], items: [], doses: []), replaced = Backup(of: moti, made: now())
        _ = try await backups.prepareRestore(of: Backup(of: store.load(), made: now()), from: .beforeRestore, keeping: replaced)
        await backups.finishRestore(worked: true, keeping: replaced)
    }

    /// Kaju is late, Bruno is due in two days and has everything a card can show. Both see the same vet.
    private static var family: [Records.Change] {
        let long = today.date(hour: 9, in: .autoupdatingCurrent).addingTimeInterval(-300 * 86_400)
        let vet = Vet(id: UUID(), name: "Dr Mehta", clinic: "City Pet Clinic", phones: [.init("+91 98765 43210", label: "mobile", isMobile: true)])
        let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: long, vets: [vet.id], usualVet: vet.id, birth: .day(Day(2022, 6, 14)))
        let kaju = Pet(id: UUID(), name: "Kaju", kind: .cat, tint: .rose, added: long.addingTimeInterval(1), vets: [vet.id], usualVet: vet.id)
        var changes: [Records.Change] = [.saveVet(vet), .savePet(bruno), .savePet(kaju)]
        func add(_ kind: TrackedItem.Kind, _ name: String, to pet: Pet, given: Day, next: Day) {
            let item = TrackedItem(id: UUID(), petID: pet.id, kind: kind, name: name)
            changes += [.saveItem(item), .saveDose(Dose(id: UUID(), itemID: item.id, given: given, nextDue: next, recorded: long, vet: kind == .licence ? nil : vet.title))]
        }
        add(.vaccine, "Rabies", to: bruno, given: Day(2029, 6, 12), next: Day(2030, 6, 12))
        add(.licence, "", to: bruno, given: Day(2029, 9, 1), next: Day(2030, 9, 1))
        add(.vaccine, "Rabies", to: kaju, given: Day(2029, 6, 5), next: Day(2030, 6, 5))
        add(.deworming, "", to: kaju, given: Day(2030, 3, 14), next: Day(2030, 6, 14))
        return changes
    }

    /// The pets a design is not drawn for: one on a dark and one on a pale colour of the owner's own, an animal without a drawing, one without a date, one without a dose, and one that is archived.
    private static var crowd: [Records.Change] {
        let long = today.date(hour: 9, in: .autoupdatingCurrent).addingTimeInterval(-300 * 86_400)
        let simba = Pet(id: UUID(), name: "Simba", kind: .dog, tint: PetTint(text: "#2B1B5A") ?? .sky, added: long, birth: .day(Day(2024, 1, 9)))
        let chikoo = Pet(id: UUID(), name: "Chikoo", kind: .rabbit, tint: .lilac, added: long.addingTimeInterval(1))
        let princess = Pet(id: UUID(), name: "Princess Cinnamon", kind: .cat, tint: PetTint(text: "#FFF3C4") ?? .sand, added: long.addingTimeInterval(2), birth: .day(Day(2029, 12, 1)))
        let pari = Pet(id: UUID(), name: "Pari", kind: .bird, tint: .slate, added: long.addingTimeInterval(3))
        let moti = Pet(id: UUID(), name: "Moti", kind: .dog, tint: .rose, archived: Day(2030, 1, 20), added: long.addingTimeInterval(4), birth: .day(Day(2015, 3, 2)))
        var changes: [Records.Change] = [simba, chikoo, princess, pari, moti].map { .savePet($0) }
        func add(_ kind: TrackedItem.Kind, _ name: String, to pet: Pet, given: [Day], next: Day?) {
            let item = TrackedItem(id: UUID(), petID: pet.id, kind: kind, name: name)
            changes.append(.saveItem(item))
            for (index, day) in given.enumerated() {
                let print = index == 0 ? SmallPrint(product: "Nobivac Rabies", batch: "A1234B") : SmallPrint()
                changes.append(.saveDose(Dose(id: UUID(), itemID: item.id, given: day, nextDue: index == 0 ? next : given[index - 1], recorded: long.addingTimeInterval(-Double(index)), vet: index == 0 ? "Dr Mehta" : nil, smallPrint: print)))
            }
        }
        add(.vaccine, "Rabies", to: simba, given: [Day(2029, 6, 10), Day(2028, 6, 8), Day(2027, 6, 1), Day(2026, 5, 30)], next: today)
        add(.vaccine, "DHPP, first and second", to: simba, given: [Day(2030, 2, 1)], next: nil)
        add(.deworming, "", to: chikoo, given: [Day(2030, 3, 11), Day(2029, 12, 11)], next: Day(2030, 6, 11))
        add(.vaccine, "Tricat", to: princess, given: [Day(2030, 2, 3)], next: Day(2031, 2, 3))
        add(.vaccine, "Rabies", to: moti, given: [Day(2029, 7, 1), Day(2028, 7, 1)], next: Day(2030, 7, 1))
        for (day, grams) in [(Day(2030, 1, 5), 10_900), (Day(2030, 3, 20), 11_700), (Day(2030, 6, 1), 12_400)] { changes.append(.saveWeight(Weight(id: UUID(), petID: simba.id, day: day, grams: grams, recorded: long))) }
        return changes
    }
}
#endif
