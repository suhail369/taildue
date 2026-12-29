import Domain
import Foundation
import Testing

/// Runs a visit against records in memory, the way the app does.
struct VisitRun {
    var state: VisitMachine.State
    var records: Records
    var draft: VisitMachine.State?
    var isClosed = false
    var storageWorks = true
    var saves = 0
    let clock = AppClock(now: { Day(2026, 12, 28).date(hour: 12, in: .gmt) }, timeZone: { .gmt }, newID: { UUID() })

    init(_ records: Records, _ state: VisitMachine.State? = nil) {
        self.records = records
        self.state = state ?? VisitMachine.new(id: UUID(), list: DueList(records, today: Day(2026, 12, 28)), records: records, today: Day(2026, 12, 28))
    }

    mutating func send(_ events: VisitMachine.Event...) {
        for event in events {
            let (next, effects) = VisitMachine.handle(event, in: state, context: .init(clock: clock, records: records))
            state = next
            for effect in effects {
                switch effect {
                case .store(let changes, let request):
                    if storageWorks { records.apply(changes); saves += 1 }
                    send(storageWorks ? .stored(request) : .notStored(request))
                case .keepDraft(let state): draft = state
                case .dropDraft(state.id): draft = nil
                case .dropDraft: Issue.record("the draft of another visit")
                case .close: isClosed = true
                }
            }
        }
    }

    var missing: VisitMachine.Missing? { VisitMachine.missing(state, today: clock.today, records: records) }
    var doses: [VisitMachine.Given] { VisitMachine.doses(of: state, records) }
}

struct VisitMachineTests {
    let today = Day(2026, 12, 28)
    let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
    let mithu = Pet(id: UUID(), name: "Mithu", kind: .cat, tint: .rose, added: .distantPast)
    let kaju = Pet(id: UUID(), name: "Kaju", kind: .cat, tint: .sand, added: .distantPast)
    let rabies: TrackedItem, worms: TrackedItem, records: Records
    let wormsOfMithu = Treatment(.deworming), dhpp = Treatment(.vaccine, "DHPP")

    init() {
        rabies = TrackedItem(id: UUID(), petID: bruno.id, kind: .vaccine, name: "Rabies", firstDue: Day(2026, 12, 23))
        worms = TrackedItem(id: UUID(), petID: mithu.id, kind: .deworming, name: "", firstDue: Day(2027, 1, 9))
        records = Records(pets: [bruno, mithu, kaju], items: [rabies, worms], doses: [])
    }

    func id(_ pet: Pet, _ treatment: Treatment) -> VisitMachine.Given.ID { .init(pet: pet.id, treatment: treatment) }

    @Test func severalPetsAndSeveralTreatmentsBecomeOneDoseEach() throws {
        var run = VisitRun(records)
        #expect(run.state.pets == [bruno.id, mithu.id] && run.state.order == [bruno.id, mithu.id, kaju.id], "what is due comes first and is ticked")
        run.send(.forward, .treatment(Treatment(.deworming), pet: bruno.id), .typing(" DHPP ", pet: bruno.id), .forward)
        #expect(run.state.step == .next && run.state.typing.isEmpty)
        #expect(run.doses.map(\.id) == [id(bruno, rabies.treatment), id(bruno, Treatment(.deworming)), id(bruno, dhpp), id(mithu, wormsOfMithu)])
        #expect(run.records == records, "nothing is recorded before the last step")
        run.send(.next(.oneYear, id(bruno, rabies.treatment)), .next(.threeMonths, id(mithu, wormsOfMithu)), .forward)
        #expect(run.state.step == .saved && run.saves == 1, "all doses in one go")
        let saved = try #require(run.state.saved)
        #expect(saved.day == today && saved.doses.map(\.pet.name) == ["Bruno", "Bruno", "Bruno", "Mithu"])
        #expect(saved.doses.map(\.next) == [Day(2027, 12, 28), nil, nil, Day(2027, 3, 28)], "a missing next date stays missing")
        #expect(run.records.doses.count == 4 && run.records.items.count == 4 && run.draft == nil)
        #expect(run.records.doses(of: rabies.id).first?.nextDue == Day(2027, 12, 28))
        run.send(.undo)
        #expect(run.records == records && run.state.step == .next && run.doses.first?.next == .oneYear, "one undo takes back the whole visit and keeps the answers")
        run.send(.forward, .forward)
        #expect(run.records.doses.count == 4 && run.isClosed)
    }

    @Test func saysWhatIsStillMissing() {
        var run = VisitRun(records)
        run.send(.pet(bruno.id), .pet(mithu.id))
        #expect(run.missing == .pet)
        run.send(.forward)
        #expect(run.state.step == .pets)
        run.send(.pet(kaju.id), .pet(bruno.id), .when(.picked(nil)))
        #expect(run.missing == .dose(.date))
        run.send(.when(.today(today)), .forward)
        #expect(run.missing == .treatment(pet: kaju.id), "Bruno has what was due")
        run.send(.typing("  ", pet: kaju.id))
        #expect(run.missing == .treatment(pet: kaju.id))
        run.send(.typing("FVRCP", pet: kaju.id))
        #expect(run.missing == nil)
        run.send(.forward, .next(.picked(nil), id(kaju, Treatment(.vaccine, "FVRCP"))))
        #expect(run.missing == .next(id(kaju, Treatment(.vaccine, "FVRCP")), .nextDate))
    }

    @Test func aTypedNameContinuesWhatIsThere() {
        var run = VisitRun(records)
        run.send(.forward, .treatment(rabies.treatment, pet: bruno.id), .typing("rabies ", pet: bruno.id), .addTyped(pet: bruno.id))
        #expect(run.state.has(rabies.treatment, bruno.id) && run.state.typing.isEmpty)
        run.send(.typing("RABIES", pet: bruno.id), .forward, .forward)
        #expect(run.records.items.count == 2 && run.records.doses(of: rabies.id).count == 1)
    }

    @Test func tickingAPetAgainBringsBackWhatItGot() {
        var run = VisitRun(records)
        run.send(.pet(bruno.id))
        #expect(run.doses.map(\.id.pet) == [mithu.id])
        run.send(.pet(bruno.id))
        #expect(run.doses.map(\.id.pet) == [bruno.id, mithu.id])
        run.send(.forward, .back, .back)
        #expect(run.isClosed)
    }

    @Test func passedDatesAreRecordedOnlyWhenTheOwnerAgreesToThem() {
        var run = VisitRun(records)
        run.send(.when(.picked(Day(2026, 11, 1))), .forward, .forward, .next(.oneMonth, id(bruno, rabies.treatment)), .next(.twoWeeks, id(mithu, wormsOfMithu)))
        let passed = run.doses
        #expect(run.missing == .passed(passed))
        run.send(.forward, .recordPassed([passed[0]]))
        #expect(run.records == records, "agreeing to one of them is not enough")
        run.send(.recordPassed(passed))
        #expect(run.records.doses.count == 2)
    }

    @Test func aFailedSaveRecordsNothingAndADoubleTapCountsOnce() {
        var run = VisitRun(records)
        run.send(.forward, .forward)
        run.storageWorks = false
        run.send(.forward)
        #expect(run.state.work == .failed && run.state.step == .next && run.state.saved == nil && run.records == records && run.draft != nil)
        let context = VisitMachine.Context(clock: run.clock, records: run.records)
        let (saving, first) = VisitMachine.handle(.forward, in: run.state, context: context)
        let (same, second) = VisitMachine.handle(.forward, in: saving, context: context)
        #expect(first.count == 1 && second.isEmpty && same == saving)
        #expect(VisitMachine.handle(.stored(UUID()), in: saving, context: context).0 == saving, "an answer to another request is ignored")
    }

    @Test func aReminderAboutSeveralThingsGoesStraightToTheDates() {
        let list = DueList(records, today: today)
        var run = VisitRun(records, VisitMachine.record(id: UUID(), list.entries, today: today))
        #expect(run.state.step == .record && !run.state.canGoBack && run.state.progress == nil && run.state.day == today && run.draft == nil)
        run.send(.next(.oneYear, id(bruno, rabies.treatment)), .forward)
        #expect(run.state.step == .saved && run.records.doses.count == 2)
    }

    @Test func theDayOfABookedVisitIsFilledInOnlyWhenItIsTheSameForAll() {
        func day(_ first: Day?, _ second: Day?) -> DoseDraft.When? {
            var records = records
            records.apply([records.booking(rabies.id, on: first), records.booking(worms.id, on: second)])
            return VisitMachine.record(id: UUID(), DueList(records, today: today).entries, today: today).when
        }
        #expect(day(Day(2026, 12, 26), Day(2026, 12, 26)) == .picked(Day(2026, 12, 26)))
        #expect(day(Day(2026, 12, 26), Day(2026, 12, 24)) == .picked(nil))
        #expect(day(Day(2026, 12, 26), nil) == .picked(nil))
        #expect(day(nil, nil) == .today(today))
    }

    @Test func aDraftComesBackAsItIsToday() throws {
        var run = VisitRun(records)
        run.send(.forward, .treatment(dhpp, pet: bruno.id), .forward, .next(.oneYear, id(bruno, dhpp)), .next(.picked(nil), id(mithu, wormsOfMithu)))
        let draft = try JSONDecoder().decode(VisitMachine.State.self, from: JSONEncoder().encode(#require(run.draft)))
        func resumed(_ change: (inout Records) -> Void = { _ in }) -> VisitMachine.State? {
            var records = records
            change(&records)
            let tomorrow = today.adding(days: 1)
            return VisitMachine.resume(draft, list: DueList(records, today: tomorrow), records: records, today: tomorrow)
        }
        #expect(resumed()?.when == .picked(today) && resumed()?.given.map(\.next) == [nil, nil, .oneYear] && resumed()?.step == .next)
        let recorded = resumed { $0.apply([.saveDose(Dose(id: UUID(), itemID: rabies.id, given: today, nextDue: nil, recorded: .distantPast))]) }
        #expect(recorded?.has(rabies.treatment, bruno.id) == false && recorded?.has(dhpp, bruno.id) == true, "recorded in another way since")
        let bare = resumed { $0.apply([.saveDose(Dose(id: UUID(), itemID: worms.id, given: today, nextDue: nil, recorded: .distantPast))]) }
        #expect(bare?.step == .given, "Mithu has nothing left, so the owner sees that")
        #expect(resumed { $0.apply([.deletePet(bruno.id)]) }?.pets == [mithu.id])
        #expect(resumed { $0.apply([.deletePet(bruno.id), .deletePet(mithu.id)]) } == nil)
        let reminder = VisitMachine.record(id: UUID(), DueList(records, today: today).entries, today: today)
        #expect(VisitMachine.resume(reminder, list: DueList(Records(), today: today), records: Records(), today: today) == nil)
    }

    @Test func aPhotoBelongsToThePetWhoseBookletItIsIn() {
        let page = BookletPhoto(id: UUID(), petID: bruno.id, added: .distantPast)
        var with = records
        with.apply([.savePhoto(page)])
        var run = VisitRun(with)
        run.send(.forward, .photo(page.id, pet: bruno.id), .forward, .forward)
        #expect(run.records.doses(from: page.id).map(\.itemID) == [rabies.id])
    }

    struct Tick: Decodable { let why: String, today: Day, kind: TrackedItem.Kind?, next: Day?, booked: Day?, ticked: Bool }
    struct VetCase: Decodable { let why: String, today: Day, visit: Day, usual: [String?], vet: String? }

    @Test func onlyWhatIsExpectedIsTicked() throws {
        for example in try SharedCases.read("visit-ticks", as: Tick.self) {
            var records = Records(pets: [bruno, kaju], items: [TrackedItem(id: rabies.id, petID: bruno.id, kind: example.kind ?? .vaccine, name: example.kind == nil ? "Rabies" : "", firstDue: example.next)], doses: [])
            if let booked = example.booked { records.apply([records.booking(rabies.id, on: booked)]) }
            let visit = VisitMachine.new(id: UUID(), list: DueList(records, today: example.today), records: records, today: example.today)
            #expect(visit.pets.contains(bruno.id) == example.ticked && visit.has(records.items[rabies.id]!.treatment, bruno.id) == example.ticked, "\(example.why)")
        }
    }

    @Test func theVetIsFilledInOnlyWhenThereIsNoDoubt() throws {
        for example in try SharedCases.read("visit-vet", as: VetCase.self) {
            let vets = Set(example.usual.compactMap(\.self)).map { Vet(id: UUID(), name: $0, clinic: "", phones: [], addresses: []) }
            let pets = example.usual.map { name in
                var pet = Pet(id: UUID(), name: "Pet", kind: .dog, tint: .sky, added: .distantPast)
                if let vet = vets.first(where: { $0.name == name }) { (pet.vets, pet.usualVet) = ([vet.id], vet.id) }
                return pet
            }
            var run = VisitRun(Records(pets: pets, items: [], doses: [], vets: vets))
            for pet in pets where !run.state.pets.contains(pet.id) { run.send(.pet(pet.id)) }
            run.send(.when(example.visit == example.today ? .today(example.today) : .picked(example.visit)))
            #expect(VisitMachine.vet(of: run.state, today: example.today, records: run.records)?.name == example.vet, "\(example.why)")
        }
    }

    /// Whatever is tapped, in any order: all doses of a visit or none, and Undo leaves no trace.
    @Test func randomTapsNeverRecordHalfAVisit() throws {
        var visits = 0, undone = 0
        for seed in 0..<600 {
            var random = Seeded(seed), run = VisitRun(records)
            for _ in 0..<40 {
                let pet = [bruno, mithu, kaju].randomElement(using: &random)!.id, before = run.records, expected = run.doses.count, step = run.state.step
                let given = run.state.given.randomElement(using: &random)?.id ?? id(kaju, dhpp)
                let next: DoseDraft.Next? = [nil, .oneYear, .twoWeeks, .picked(nil), .picked(Day(2026, 12, 1))].randomElement(using: &random)!
                let when: DoseDraft.When = [.today(today), .picked(nil), .picked(Day(2026, 11, 20)), .notYet(due: nil)].randomElement(using: &random)!
                run.storageWorks = Int.random(in: 0..<5, using: &random) > 0
                let events: [VisitMachine.Event] = [.pet(pet), .when(when), .treatment(Treatment.usual.randomElement(using: &random)!, pet: pet), .typing(["", " Rabies", "DHPP"].randomElement(using: &random)!, pet: pet),
                                                    .addTyped(pet: pet), .next(next, given), .smallPrint(SmallPrint(batch: " A1 "), given), .forward, .forward, .forward, .recordPassed(run.doses), .back, .undo]
                run.send(events.randomElement(using: &random)!)
                let added = run.records.doses.count - before.doses.count
                if step != .saved, run.state.step == .saved { #expect(added == expected && run.draft == nil); visits += 1 }
                else if step == .saved, run.state.step != .saved { #expect(run.records == records && run.draft == run.state); undone += 1 }
                else { #expect(added == 0) }
                if let draft = run.draft { #expect(try JSONDecoder().decode(VisitMachine.State.self, from: JSONEncoder().encode(draft)).given == draft.given) }
            }
        }
        #expect(visits > 300 && undone > 100, "\(visits) visits, \(undone) taken back")
    }
}
