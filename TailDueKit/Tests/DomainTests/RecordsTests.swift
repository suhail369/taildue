import Domain
import Foundation
import Testing

struct RecordsTests {
    let today = Day(2026, 12, 28)
    let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
    var rabies: TrackedItem { TrackedItem(id: brunoRabies, petID: bruno.id, kind: .vaccine, name: "Rabies", firstDue: Day(2025, 1, 12)) }
    let brunoRabies = UUID()

    func dose(_ given: Day, next: Day?, recorded: Double = 0) -> Dose {
        Dose(id: UUID(), itemID: brunoRabies, given: given, nextDue: next, recorded: Date(timeIntervalSince1970: recorded))
    }

    @Test func onlyTheNewestDoseSetsTheNextDate() {
        var records = Records(pets: [bruno], items: [rabies], doses: [])
        #expect(records.nextDue(of: rabies) == Day(2025, 1, 12))
        let newest = dose(today, next: Day(2027, 12, 28))
        records.apply([.saveDose(newest), .saveDose(dose(Day(2025, 1, 14), next: Day(2026, 1, 14), recorded: 9))])
        #expect(records.nextDue(of: rabies) == Day(2027, 12, 28), "an old page typed in later changes nothing")
        records.apply([.deleteDose(newest.id)])
        #expect(records.nextDue(of: rabies) == Day(2026, 1, 14), "deleting a dose falls back to the one before")
    }

    @Test func newestDoseWithoutADateIsNeverUpToDate() {
        let records = Records(pets: [bruno], items: [rabies], doses: [dose(Day(2025, 1, 14), next: Day(2027, 6, 1)), dose(today, next: nil)])
        #expect(DueList(records, today: today).entries.map(\.state) == [.noDate])
    }

    @Test func archivedPetLeavesTheDueListAndComesBack() {
        var records = Records(pets: [bruno], items: [rabies], doses: []), gone = bruno
        gone.archived = today
        records.apply([.savePet(gone)])
        #expect(DueList(records, today: today).entries.isEmpty)
        #expect(records.items(of: bruno.id).count == 1, "the records stay")
        records.apply([.savePet(bruno)])
        #expect(DueList(records, today: today).entries.count == 1)
    }

    @Test func deletingAPetDeletesItsRecords() {
        var records = Records(pets: [bruno], items: [rabies], doses: [dose(today, next: nil)])
        records.apply([.deletePet(bruno.id)])
        #expect(records == Records())
    }

    @Test func theSameNameWrittenDifferentlyIsOneItem() {
        #expect(rabies.isSame(kind: .vaccine, name: " rabies "))
        #expect(!rabies.isSame(kind: .vaccine, name: "DHPPi"))
        #expect(!rabies.isSame(kind: .deworming, name: "Rabies"))
    }

    @Test func overdueComesFirstAndUndatedLast() {
        let items = [("Later", 90), ("Overdue", -5), ("Undated", nil), ("Soon", 12)].map { name, days in
            TrackedItem(id: UUID(), petID: bruno.id, kind: .vaccine, name: name, firstDue: days.map { today.adding(days: $0) })
        }
        #expect(DueList(Records(pets: [bruno], items: items, doses: []), today: today).entries.map(\.item.name) == ["Overdue", "Soon", "Later", "Undated"])
    }
}
