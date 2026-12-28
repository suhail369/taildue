import Domain
import Foundation
import Testing

struct LicenceTests {
    struct Example: Decodable { let why: String, today: Day, before: Day?, ends: Day?, canSave: Bool, hasRunOut: Bool }

    let today = Day(2026, 12, 28), now = Date(timeIntervalSince1970: 1_798_450_860)
    let loki = Pet(id: UUID(), name: "Loki", kind: .cat, tint: .sand, added: .distantPast)

    /// Fills in the form and saves it, or taps "Delete".
    func fill(_ draft: LicenceDraft, _ records: inout Records, ends: Day? = nil, photo: UUID? = nil, delete: Bool = false) -> [Records.Change] {
        var draft = draft
        if let ends { draft.ends = ends }
        if let photo {
            draft.photo.handle(.chosen(request: photo))
            draft.photo.handle(.kept(photo: photo, request: photo))
        }
        let changes = delete ? draft.delete! : draft.save, undo = records.undo(of: changes)
        records.apply(changes)
        return undo
    }

    func new(_ records: Records, on day: Day? = nil) -> LicenceDraft {
        .new(for: loki.id, records: records, today: day ?? today, now: day?.date(hour: 9, in: .gmt) ?? now, newID: UUID.init)
    }
    func change(_ records: Records) throws -> LicenceDraft {
        let item = try #require(records.licence(of: loki.id))
        return try #require(LicenceDraft.change(item, records: records, now: now))
    }

    @Test func whichDaysCanBeSaved() throws {
        for example in try SharedCases.read("licence-dates", as: Example.self) {
            var records = Records(pets: [loki], items: [], doses: [])
            if let before = example.before { _ = fill(new(records, on: before.adding(days: -365)), &records, ends: before) }
            var draft = new(records, on: example.today)
            #expect(draft.ends == nil && draft.purpose == (example.before == nil ? .add : .renew) && !draft.isComplete)
            draft.ends = example.ends
            #expect(draft.isComplete == example.canSave && draft.hasRunOut(today: example.today) == example.hasRunOut, "\(example.why)")
        }
    }

    @Test func aRenewedLicenceTakesThePlaceOfTheOldOne() throws {
        var records = Records(pets: [loki], items: [], doses: [])
        _ = fill(new(records), &records, ends: Day(2027, 1, 9))
        let item = try #require(records.licence(of: loki.id))
        #expect(records.nextDue(of: item) == Day(2027, 1, 9) && DueList(records, today: today).entries.map(\.state) == [.soon(days: 12)])
        records.apply([records.reminding(item.id, on: today.adding(days: 7))])
        let undo = fill(new(records), &records, ends: Day(2028, 1, 9))
        #expect(records.items.count == 1 && records.doses(of: item.id).map(\.nextDue) == [Day(2028, 1, 9), Day(2027, 1, 9)], "renewed on the same day it was typed in")
        #expect(DueList(records, today: today).entries.map(\.state) == [.later] && records.plan(of: item.id) == nil, "nothing is left of the old reminder")
        records.apply(undo)
        #expect(records.nextDue(of: item) == Day(2027, 1, 9) && records.plan(of: item.id) != nil)
    }

    @Test func theNewestOneCountsAlsoWhenThePhonesDateWasWrong() throws {
        var records = Records(pets: [loki], items: [], doses: [])
        _ = fill(new(records, on: Day(2030, 1, 1)), &records, ends: Day(2027, 1, 9))
        _ = fill(new(records), &records, ends: Day(2028, 1, 9))
        #expect(records.licence(of: loki.id).flatMap(records.nextDue) == Day(2028, 1, 9))
    }

    @Test func aChangedDateStaysAfterTheOneBefore() throws {
        var records = Records(pets: [loki], items: [], doses: [])
        _ = fill(new(records), &records, ends: Day(2027, 1, 9))
        #expect(try change(records).earliest == nil && change(records).ends == Day(2027, 1, 9))
        _ = fill(new(records), &records, ends: Day(2028, 1, 9))
        let draft = try change(records)
        #expect(draft.purpose == .change && draft.earliest == Day(2027, 1, 10))
        _ = fill(draft, &records, ends: Day(2028, 1, 10))
        #expect(records.doses.count == 2 && records.doses.values.contains { $0.nextDue == Day(2028, 1, 10) && $0.given == today })
    }

    /// A photo of a licence that is gone would stand on the due list as "No dates added yet".
    @Test func thePhotoGoesWithItsLicence() throws {
        var records = Records(pets: [loki], items: [], doses: []), before = records
        let first = UUID(), second = UUID()
        _ = fill(new(records), &records, ends: Day(2027, 1, 9), photo: first)
        #expect(records.photos == [first] && records.booklet[first].map { records.note(on: $0) } == .licence && records.booklet[first]?.added == now)
        _ = fill(try change(records), &records, photo: second)
        #expect(records.photos == [second] && records.doses.values.map(\.photo) == [second])

        before = records
        var draft = try change(records)
        draft.photo.handle(.removed)
        let back = fill(draft, &records)
        #expect(records.photos.isEmpty && records.doses.count == 1)
        records.apply(back)
        #expect(records == before)

        let undo = fill(try change(records), &records, delete: true)
        #expect(records == Records(pets: [loki], items: [], doses: []), "nothing stays behind")
        records.apply(undo)
        #expect(records == before)
    }

    @Test func deletingARenewalBringsTheOldLicenceBack() throws {
        var records = Records(pets: [loki], items: [], doses: [])
        _ = fill(new(records), &records, ends: Day(2027, 1, 9), photo: UUID())
        let before = records
        _ = fill(new(records), &records, ends: Day(2028, 1, 9), photo: UUID())
        #expect(records.photos.count == 2)
        _ = fill(try change(records), &records, delete: true)
        #expect(records == before)
    }

    /// A page that vaccines were typed in from belongs to them too.
    @Test func aPhotoThatADoseNeedsStays() throws {
        let page = UUID(), rabies = TrackedItem(id: UUID(), petID: loki.id, kind: .vaccine, name: "Rabies")
        var records = Records(pets: [loki], items: [], doses: [])
        _ = fill(new(records), &records, ends: Day(2027, 1, 9), photo: page)
        records.apply([.saveItem(rabies), .saveDose(Dose(id: UUID(), itemID: rabies.id, given: today, nextDue: nil, recorded: now, photo: page))])
        _ = fill(try change(records), &records, delete: true)
        #expect(records.photos == [page] && records.doses.values.map(\.photo) == [page])
    }

    @Test func nothingIsSavedWhileThePhotoIsComing() {
        var draft = new(Records(pets: [loki], items: [], doses: []))
        draft.ends = Day(2027, 1, 9)
        draft.photo.handle(.chosen(request: UUID()))
        #expect(!draft.isComplete)
    }

    /// The pet has not seen a vet yet, so the due list still asks for its first sticker.
    @Test func aLicenceIsNotAVaccine() {
        var records = Records(pets: [loki], items: [], doses: [])
        _ = fill(new(records), &records, ends: Day(2027, 1, 9))
        let list = DueList(records, today: today), visit = VisitMachine.new(id: UUID(), list: list, records: records, today: today)
        #expect(list.waiting == [loki] && list.entries.allSatisfy { $0.isUrgent && !$0.isExpected })
        #expect(visit.given.isEmpty && VisitMachine.treatments(for: loki.id, in: visit, records) == Treatment.usual)
        #expect(VaccineCard(of: loki, in: records, on: today) == nil)
    }

    /// Only the first one gets the big card, and health goes before paper.
    @Test func aVaccineOnTheSameDayComesFirst() throws {
        for _ in 1...5 {
            var records = Records(pets: [loki], items: [], doses: [])
            let rabies = TrackedItem(id: UUID(), petID: loki.id, kind: .vaccine, name: "Rabies", firstDue: Day(2027, 1, 9))
            records.apply([.saveItem(rabies)])
            _ = fill(new(records), &records, ends: Day(2027, 1, 9))
            #expect(DueList(records, today: today).entries.map(\.item.isLicence) == [false, true])
            _ = fill(try change(records), &records, ends: Day(2027, 1, 8))
            #expect(DueList(records, today: today).entries.map(\.item.isLicence) == [true, false])
        }
    }

    @Test func anArchivedPetsLicenceDoesNotRunOut() {
        var records = Records(pets: [loki], items: [], doses: []), gone = loki
        _ = fill(new(records), &records, ends: Day(2027, 1, 9))
        gone.archived = today
        records.apply([.savePet(gone)])
        #expect(DueList(records, today: today).entries.isEmpty && records.licence(of: loki.id) != nil)
    }
}
