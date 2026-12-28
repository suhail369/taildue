import Domain
import Foundation
import Testing

struct BookletTests {
    struct Example: Decodable { let why: String, doses: Int, licence: Bool?, done: Bool, archived: Bool?, note: String, onDueList: Bool }

    let today = Day(2026, 12, 28)
    let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
    let page = UUID(), rabies = UUID()

    func photo(done: Bool = false) -> BookletPhoto { BookletPhoto(id: page, petID: bruno.id, added: .distantPast, isDone: done) }

    func records(doses: Int, photo: BookletPhoto, archived: Bool = false) -> Records {
        var pet = bruno
        if archived { pet.archived = today }
        return Records(pets: [pet], items: [TrackedItem(id: rabies, petID: bruno.id, kind: .vaccine, name: "Rabies")],
                       doses: (0..<doses).map { Dose(id: UUID(), itemID: rabies, given: today.adding(days: -$0), nextDue: nil, recorded: .distantPast, photo: page) }, booklet: [photo])
    }

    @Test func whatIsSaidAboutAPhoto() throws {
        for example in try SharedCases.read("booklet-photos", as: Example.self) {
            let photo = photo(done: example.done)
            var records = records(doses: example.doses, photo: photo, archived: example.archived == true)
            if example.licence == true {
                let licence = TrackedItem(id: UUID(), petID: bruno.id, kind: .licence, name: "")
                records.apply([.saveItem(licence), .saveDose(Dose(id: UUID(), itemID: licence.id, given: today, nextDue: today, recorded: .distantPast, photo: page))])
            }
            let note: BookletPhoto.Note = switch example.note { case "done": .done; case "doses": .doses(example.doses); case "licence": .licence; default: .noDates }
            #expect(records.note(on: photo) == note, "\(example.why)")
            #expect(DueList(records, today: today).undated.isEmpty != example.onDueList, "\(example.why)")
        }
    }

    @Test func deletingAPhotoKeepsItsDoses() throws {
        var records = records(doses: 3, photo: photo())
        records.apply([.deletePhoto(page)])
        #expect(records.doses.count == 3 && records.doses.values.allSatisfy { $0.photo == nil } && records.booklet.isEmpty && records.photos.isEmpty)
    }

    @Test func deletingAPetDeletesItsBooklet() {
        var records = records(doses: 1, photo: photo())
        #expect(records.photos == [page])
        records.apply([.deletePet(bruno.id)])
        #expect(records == Records())
    }

    @Test func aDoseNeverPointsAtAnotherPetsPhoto() throws {
        let loki = Pet(id: UUID(), name: "Loki", kind: .cat, tint: .sand, added: .distantPast), other = BookletPhoto(id: UUID(), petID: loki.id, added: .distantPast)
        var records = records(doses: 1, photo: photo())
        var dose = try #require(records.doses.values.first)
        for wrong in [other.id, UUID()] {
            dose.photo = wrong
            records.apply([.savePet(loki), .savePhoto(other), .saveDose(dose)])
            #expect(records.doses[dose.id]?.photo == nil)
        }
    }

    // MARK: While adding a dose

    @Test func aDoseRemembersItsPhotoAndUndoKeepsIt() throws {
        var run = AddRun()
        run.addBruno()
        let pet = try #require(run.records.pets.values.first), photo = BookletPhoto(id: page, petID: pet.id, added: .distantPast)
        run.records.apply([.savePhoto(photo)])
        run.send(.page(page), .choose(.rabies), .when(.today(today)))
        let draft = try JSONDecoder().decode(AddMachine.State.self, from: JSONEncoder().encode(run.drafts[pet.id]))
        #expect(AddMachine.resume(draft, pet: pet, today: today, records: run.records).page == page)
        #expect(AddMachine.resume(draft, pet: pet, today: today, records: Records()).page == nil, "deleted meanwhile")

        run.send(.nextFromSamePage)
        #expect(run.state.step == .sticker && run.state.choice == .rabies, "only after saving")
        run.send(.forward, .next(.oneYear), .forward)
        #expect(run.records.note(on: photo) == .doses(1))
        run.send(.undo)
        #expect(run.records.note(on: photo) == .noDates && run.state.page == page && run.records.booklet[page] != nil)
        run.send(.forward, .nextFromSamePage)
        #expect(run.state.step == .sticker && run.state.choice == nil && run.state.page == page && run.drafts.isEmpty)
        run.send(.choose(.deworming), .when(.today(today)), .forward, .forward)
        #expect(run.records.note(on: photo) == .doses(2))
    }

    // MARK: Adding photos

    /// Answers in the way the test says, and holds what the phone would hold.
    struct Phone {
        var state = BookletImport(), files: Set<UUID> = [], booklet: [BookletPhoto] = [], finished: [[UUID]] = [], asked: [Int] = []
        var waiting: [BookletImport.Effect] = []
        let clock = AppClock(now: { Date(timeIntervalSince1970: 9) }, timeZone: { .gmt }, newID: { UUID() })

        mutating func send(_ event: BookletImport.Event) { waiting += state.handle(event, for: UUID(), clock: clock) }

        mutating func answer(works: Bool) {
            guard !waiting.isEmpty else { return }
            switch waiting.removeFirst() {
            case .keep(let index, let id):
                asked.append(index)
                if works { files.insert(id) }
                send(works ? .kept(id) : .notKept(id))
            case .store(let photo):
                if works { booklet.append(photo) }
                send(works ? .stored(photo.id) : .notStored(photo.id))
            case .remove(let id): files.remove(id)
            case .finish(let photos): finished.append(photos)
            }
        }
    }

    @Test func pagesKeepTheirOrder() {
        var phone = Phone()
        phone.send(.chosen(3))
        #expect(phone.state.isAdding && phone.state.current == 1 && phone.state.chosen == 3)
        while !phone.waiting.isEmpty { phone.answer(works: true) }
        #expect(!phone.state.isAdding && phone.state.failed == 0 && phone.asked == [0, 1, 2])
        #expect(phone.booklet.sorted { $0.added < $1.added } == phone.booklet && Set(phone.booklet.map(\.added)).count == 3)
        #expect(phone.finished == [phone.booklet.map(\.id)])
    }

    @Test func aLateAnswerChangesNothing() {
        var phone = Phone()
        phone.send(.chosen(1))
        let before = phone.state
        for event in [BookletImport.Event.kept(UUID()), .notKept(UUID()), .stored(UUID()), .notStored(UUID()), .chosen(0)] { phone.send(event) }
        #expect(phone.state == before && phone.waiting.count == 1)
    }

    /// Whatever fails and whenever more are chosen: every picture is asked for once, and is in the booklet or counted as failed.
    @Test(arguments: 0..<200) func noPictureIsForgotten(seed: Int) {
        var phone = Phone(), random = Seeded(seed), chosen = 0
        func some() -> Int { Int.random(in: 1...4, using: &random) }
        for _ in 0..<some() {
            let first = some()
            (chosen, phone.booklet, phone.files, phone.asked, phone.finished) = (first, [], [], [], [])
            phone.send(.chosen(first))
            while !phone.waiting.isEmpty {
                if phone.state.isAdding, Int.random(in: 0..<8, using: &random) == 0 { let more = some(); chosen += more; phone.send(.chosen(more)) }
                phone.answer(works: Int.random(in: 0..<4, using: &random) > 0)
            }
            #expect(phone.asked == Array(0..<chosen) && phone.state.chosen == chosen)
            #expect(phone.booklet.count + phone.state.failed == chosen && phone.finished == [phone.booklet.map(\.id)] && phone.state.added == phone.booklet.map(\.id))
            #expect(phone.files == Set(phone.booklet.map(\.id)), "no file is left that the booklet does not know")
        }
    }
}
