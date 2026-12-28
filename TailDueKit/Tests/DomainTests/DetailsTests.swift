import Domain
import Foundation
import Testing

struct DetailsTests {
    struct AgeCase: Decodable { let why: String, born: Birth, today: Day, count: Int?, unit: Age.Unit?, months: Int?, about: Bool? }
    struct Chip: Decodable { let why: String, typed: String, doubt: String?, digits: Int? }

    let today = Day(2026, 12, 28)
    let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, photo: UUID(), added: .distantPast)

    func allergy(_ what: String, _ level: Allergy.Level? = nil, added: Double = 0) -> Allergy { Allergy(id: UUID(), petID: bruno.id, what: what, level: level, added: Date(timeIntervalSince1970: added)) }
    func note(_ text: String, on day: Day, recorded: Double = 0) -> PetNote { PetNote(id: UUID(), petID: bruno.id, day: day, text: text, recorded: Date(timeIntervalSince1970: recorded)) }

    // MARK: Shared with Android

    @Test func anAgeIsSaidTheWayPeopleSayIt() throws {
        for example in try SharedCases.read("pet-ages", as: AgeCase.self) {
            let age = example.count.map { Age($0, example.unit!, months: example.months ?? 0, isAbout: example.about!) }
            #expect(example.born.age(on: example.today) == age, "\(example.why)")
        }
    }

    @Test func anOddChipNumberIsPointedOut() throws {
        for example in try SharedCases.read("chip-numbers", as: Chip.self) {
            let doubt: ChipNumber.Doubt? = example.digits.map { .length($0) } ?? (example.doubt == nil ? nil : .notOnlyDigits)
            #expect(ChipNumber.doubt(about: example.typed) == doubt, "\(example.why)")
        }
    }

    // MARK: Birthday

    @Test func everyBirthdayComesBackFromItsText() {
        for year in [1926, 2000, 2026] {
            #expect(Birth(text: Birth.year(year).text) == .year(year))
            for month in 1...12 { #expect(Birth(text: Birth.month(month, year: year).text) == .month(month, year: year)) }
        }
        #expect(Birth(text: "2024-02-29") == .day(Day(2024, 2, 29)))
        #expect(["", "2022-13", "2023-02-29", "2022-06-14-01", "June 2022", "2022-", "0"].allSatisfy { Birth(text: $0) == nil })
    }

    /// Nobody's age jumps back or skips a birthday.
    @Test func anAgeNeverGoesDown() throws {
        for start in [Day(2024, 2, 29), Day(2023, 12, 31), Day(2024, 1, 30)] {
            for birth in [Birth.day(start), .month(start.month, year: start.year), .year(start.year)] {
                var before = 0
                for days in 0..<2_000 {
                    let age = try #require(birth.age(on: start.adding(days: days)))
                    #expect((0...11).contains(age.months) && (age.unit == .year || age.months == 0))
                    let size = age.count * [Age.Unit.day: 1, .week: 7, .month: 28, .year: 336][age.unit]! + age.months * 28
                    #expect(size >= before, "\(birth.text) after \(days) days")
                    before = size
                }
            }
        }
    }

    @Test func aBirthdayCanBeAnythingFromADayToAYear() {
        var draft = BirthDraft(nil)
        #expect(draft.birth == nil && !draft.isUnfinished && draft.start(today: today) == today)
        draft.handle(.precision(.about), today: today)
        #expect(draft.isUnfinished, "nothing is chosen for the owner")
        draft.handle(.year(2022), today: today)
        #expect(draft.birth == .year(2022))
        draft.handle(.month(6), today: today)
        #expect(draft.birth == .month(6, year: 2022))
        draft.handle(.precision(.exact), today: today)
        #expect(draft.birth == nil && draft.isUnfinished && draft.start(today: today) == Day(2022, 6, 1), "the calendar opens there")
        draft.handle(.day(Day(2022, 7, 14)), today: today)
        #expect(draft.birth == .day(Day(2022, 7, 14)))
        draft.handle(.precision(.about), today: today)
        #expect(draft.birth == .month(7, year: 2022))
        draft.handle(.precision(.unknown), today: today)
        #expect(draft.birth == nil && !draft.isUnfinished)
        draft.handle(.precision(.exact), today: today)
        #expect(draft.birth == .day(Day(2022, 7, 14)), "changing one's mind twice loses nothing")
        draft.handle(.month(nil), today: today)
        #expect(draft.day == nil && draft.year == 2022, "another month is another day")
    }

    @Test func aBirthdayIsNeverInTheFuture() {
        var draft = BirthDraft(.month(11, year: 2025))
        let march = Day(2026, 3, 10)
        draft.handle(.year(2026), today: march)
        #expect(draft.birth == .year(2026) && draft.months(today: march) == [1, 2, 3], "November has not come yet")
        for event in [BirthDraft.Event.month(4), .year(2027), .day(Day(2026, 3, 11))] {
            let before = draft
            draft.handle(event, today: march)
            #expect(draft == before)
        }
        #expect(BirthDraft.years(today: march).first == 2026)
    }

    // MARK: Lists

    @Test func seriousAllergiesComeFirstAndNewNotesOnTop() {
        let all = [allergy("chicken", .mild, added: 1), allergy("shampoo", added: 2), allergy("penicillin", .serious, added: 3), allergy("bees", .serious, added: 4)]
        let notes = [note("one", on: Day(2026, 10, 4), recorded: 9), note("two", on: today, recorded: 1), note("three", on: today, recorded: 2)]
        var records = Records(pets: [bruno], items: [], doses: [], allergies: all, notes: notes)
        #expect(records.allergies(of: bruno.id).map(\.what) == ["penicillin", "bees", "chicken", "shampoo"])
        #expect(records.notes(of: bruno.id).map(\.text) == ["three", "two", "one"])
        let before = records, undo = records.undo(of: [.deletePet(bruno.id)])
        records.apply([.deletePet(bruno.id)])
        #expect(records == Records(), "nothing of a deleted pet stays")
        records.apply(undo)
        #expect(records == before)
    }

    @Test func nothingIsKeptForAPetThatIsNotThere() {
        #expect(Records(pets: [], items: [], doses: [], allergies: [allergy("chicken")], notes: [note("one", on: today)]) == Records())
    }

    // MARK: Forms

    /// Runs the events and lets storage say yes to everything.
    func run<Draft>(_ form: inout FormMachine<Draft>, _ records: inout Records, _ events: FormMachine<Draft>.Event...) -> FormMachine<Draft>.Outcome? {
        var outcome: FormMachine<Draft>.Outcome?, waiting = events
        while !waiting.isEmpty {
            for effect in form.handle(waiting.removeFirst(), newID: UUID.init) {
                switch effect {
                case .store(let changes, let request):
                    records.apply(changes)
                    waiting.insert(.stored(request), at: 0)
                case .finish(let end): outcome = end
                }
            }
        }
        return outcome
    }

    @Test func anAllergyIsAddedChangedAndDeleted() {
        var records = Records(pets: [bruno], items: [], doses: []), form = FormMachine(allergy(""), isNew: true), draft = form.draft
        #expect(!form.canSave && !form.isChanged && run(&form, &records, .save, .delete) == nil && records.allergies.isEmpty)
        draft.what = "  "
        #expect(run(&form, &records, .edit(draft), .save) == nil, "spaces are not an allergy")
        (draft.what, draft.happened, draft.level) = (" penicillin ", "Swollen face\n", .serious)
        #expect(run(&form, &records, .edit(draft), .save) == .added)
        let saved = records.allergies(of: bruno.id)
        #expect(saved.map(\.what) == ["penicillin"] && saved[0].happened == "Swollen face" && saved[0].level == .serious)

        var again = FormMachine(saved[0], isNew: false), change = saved[0]
        #expect(run(&again, &records, .save) == .unchanged)
        change.level = nil
        #expect(run(&again, &records, .edit(change), .save) == .saved && records.allergies(of: bruno.id) == [change])
        var last = FormMachine(change, isNew: false), typed = change
        typed.what = ""
        #expect(run(&last, &records, .edit(typed), .delete) == .deleted && records.allergies.isEmpty, "also with an empty field")
    }

    @Test func aNoteKeepsItsDay() {
        let old = note("Changed food.", on: Day(2026, 10, 4))
        var records = Records(pets: [bruno], items: [], doses: [], notes: [old]), form = FormMachine(old, isNew: false), draft = old
        draft.text = "Changed food to the salmon one.\n"
        #expect(run(&form, &records, .edit(draft), .save) == .saved)
        #expect(records.notes(of: bruno.id).map(\.day) == [Day(2026, 10, 4)] && records.notes(of: bruno.id).map(\.text) == ["Changed food to the salmon one."])
    }

    @Test func detailsWaitForThePhotoTheNameAndTheBirthday() {
        var records = Records(pets: [bruno], items: [], doses: []), form = FormMachine(DetailsDraft(bruno), isNew: false), draft = form.draft
        #expect(run(&form, &records, .delete) == nil && run(&form, &records, .save) == .unchanged)
        draft.birth.handle(.precision(.exact), today: today)
        #expect(run(&form, &records, .edit(draft), .save) == nil && !form.isChanged, "no day was tapped yet")
        draft.birth.handle(.day(Day(2022, 6, 14)), today: today)
        let request = UUID(), photo = UUID()
        draft.photo.handle(.chosen(request: request))
        #expect(run(&form, &records, .edit(draft), .save) == nil, "the photo is still coming")
        draft.photo.handle(.kept(photo: photo, request: request))
        (draft.pet.breed, draft.pet.sex, draft.pet.chip) = (" Indie", .male, "900 000 000 000 001 ")
        #expect(run(&form, &records, .edit(draft), .save) == .saved)
        var expected = bruno
        (expected.photo, expected.breed, expected.sex, expected.birth, expected.chip) = (photo, "Indie", .male, .day(Day(2022, 6, 14)), "900 000 000 000 001")
        #expect(records.pets[bruno.id] == expected)
        draft.pet.name = " "
        #expect(run(&form, &records, .edit(draft), .save) == nil)
    }

    @Test func aDoubleTapAndALateAnswerChangeNothing() throws {
        var draft = allergy("")
        var form = FormMachine(draft, isNew: true)
        draft.what = "penicillin"
        #expect(form.handle(.edit(draft), newID: UUID.init).isEmpty)
        let effects = form.handle(.save, newID: UUID.init), saving = form
        #expect(effects.count == 1 && form.isSaving && !form.canSave)
        for event in [FormMachine<Allergy>.Event.save, .delete, .edit(allergy("other")), .stored(UUID()), .notStored(UUID())] {
            #expect(form.handle(event, newID: UUID.init).isEmpty && form == saving)
        }
        guard case .store(_, let request) = effects[0] else { Issue.record("nothing was stored"); return }
        #expect(form.handle(.notStored(request), newID: UUID.init).isEmpty && form.work == .failed && form.draft == draft)
        #expect(form.handle(.save, newID: UUID.init).count == 1, "trying again")
    }
}
