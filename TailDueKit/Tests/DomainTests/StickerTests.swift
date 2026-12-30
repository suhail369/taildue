@testable import Domain
import Foundation
import Testing

struct StickerTests {
    // MARK: The part that is cut out

    struct Step: Decodable { let zoom: Double?, right: Double?, down: Double?, wide: Double?, high: Double? }
    struct Example: Decodable { let why: String, width: Int, height: Int, steps: [Step], x: Double, y: Double, wide: Double, high: Double, zoom: Double, closest: Double }

    @Test func examples() throws {
        for example in try SharedCases.read("sticker-cuts", as: Example.self) {
            var cut = StickerCut(width: example.width, height: example.height)
            for step in example.steps {
                if let zoom = step.zoom { cut.zoom(to: zoom) } else if step.wide != nil || step.high != nil { cut.stretch(wide: step.wide ?? 1, high: step.high ?? 1) } else { cut.move(right: step.right ?? 0, down: step.down ?? 0) }
            }
            for (found, wanted) in [(cut.x, example.x), (cut.y, example.y), (cut.wide, example.wide), (cut.high, example.high), (cut.zoom, example.zoom), (cut.closest, example.closest)] {
                #expect(abs(found - wanted) < 0.001, "\(example.why)")
            }
        }
    }

    /// Fingers do anything, in any order. An empty strip beside the page must never get into the sticker.
    @Test func neverOutsideThePage() {
        var random = Seeded(7)
        for _ in 0..<500 {
            var cut = StickerCut(width: .random(in: 1...3000, using: &random), height: .random(in: 1...3000, using: &random))
            for _ in 0..<20 {
                switch Int.random(in: 0...3, using: &random) {
                case 0: cut.zoom(to: .random(in: -1...30, using: &random))
                case 1: cut.move(right: .random(in: -3...3, using: &random), down: .random(in: -3...3, using: &random))
                case 2: cut.stretch(wide: .random(in: 0...4, using: &random), high: .random(in: 0...4, using: &random))
                default: cut.show(x: .random(in: -9000...9000, using: &random), y: .random(in: -9000...9000, using: &random), wide: .random(in: -10...9000, using: &random), high: .random(in: -10...9000, using: &random))
                }
                #expect(cut.x >= 0 && cut.y >= 0 && cut.x + cut.wide <= cut.width + 0.001 && cut.y + cut.high <= cut.height + 0.001)
                #expect(cut.wide >= cut.shortest.wide - 0.001 && cut.high >= cut.shortest.high - 0.001 && cut.zoom >= 0.999 && cut.zoom <= cut.closest + 0.001)
            }
        }
    }

    @Test func onlyAWholePageIsWorthCutting() {
        #expect(StickerCut.isWorthIt(width: 1200, height: 1600) && StickerCut.isWorthIt(width: 1280, height: 720))
        #expect(!StickerCut.isWorthIt(width: 474, height: 193) && !StickerCut.isWorthIt(width: 1600, height: 590))
    }

    // MARK: Whose sticker it is

    let page = UUID(), other = UUID(), kaju = Pet(id: UUID(), name: "Kaju", kind: .cat, tint: .sky, added: .distantPast)
    let rabies = UUID(), tricat = UUID(), licence = UUID()
    let clock = AppClock(now: { Date(timeIntervalSince1970: 9) }, timeZone: { .gmt }, newID: { UUID() })

    func dose(_ item: UUID, _ year: Int, photo: UUID?) -> Dose { Dose(id: UUID(), itemID: item, given: Day(year, 8, 11), nextDue: nil, recorded: .distantPast, photo: photo) }

    func records(_ doses: [Dose], isDone: Bool = false) -> Records {
        let loki = Pet(id: UUID(), name: "Loki", kind: .cat, tint: .sand, added: .distantPast), his = TrackedItem(id: UUID(), petID: loki.id, kind: .vaccine, name: "Rabies")
        return Records(pets: [kaju, loki], items: [TrackedItem(id: rabies, petID: kaju.id, kind: .vaccine, name: "Rabies"), TrackedItem(id: tricat, petID: kaju.id, kind: .vaccine, name: "Tricat"),
                                                    TrackedItem(id: licence, petID: kaju.id, kind: .licence, name: ""), his],
                       doses: doses + [dose(his.id, 2026, photo: nil)], booklet: [BookletPhoto(id: page, petID: kaju.id, added: .distantPast, isDone: isDone), BookletPhoto(id: other, petID: kaju.id, added: .distantPast)])
    }

    @Test func dosesOfThePageComeFirst() {
        let old = dose(rabies, 2022, photo: page), new = dose(tricat, 2024, photo: page), bare = dose(tricat, 2025, photo: nil)
        let records = records([bare, old, new, dose(rabies, 2026, photo: other), dose(licence, 2026, photo: nil), dose(licence, 2025, photo: page)])
        #expect(records.stickerDoses(on: page).map(\.id) == [new.id, old.id, bare.id], "not of another page, another pet or the licence")
        #expect(records.stickerDoses(on: UUID()).isEmpty)
    }

    /// Answers in the way the test says, and holds what the phone would hold.
    struct Phone {
        var records: Records, state = StickerMachine(), files: Set<UUID> = [], shown: UUID? = nil, waiting: [StickerMachine.Effect] = []
        let clock: AppClock

        mutating func send(_ event: StickerMachine.Event) { waiting += state.handle(event, in: records, clock: clock) }

        mutating func answer(works: Bool = true) {
            guard !waiting.isEmpty else { return }
            switch waiting.removeFirst() {
            case .open(_, let request): send(works ? .opened(request: request) : .notOpened(request: request))
            case .keep(let id):
                if works { files.insert(id) }
                send(works ? .kept(id) : .notKept(id))
            case .store(let changes, let id):
                if works { records.apply(changes) }
                send(works ? .stored(id) : .notStored(id))
            case .remove(let id): files.remove(id)
            case .show(let id): shown = id
            }
        }
    }

    func phone(_ records: Records, for dose: UUID?) -> Phone {
        var phone = Phone(records: records, clock: clock)
        phone.send(.asked(page: page, dose: dose))
        phone.answer()
        return phone
    }

    @Test func theDoseGetsItsOwnSticker() throws {
        let one = dose(rabies, 2022, photo: page), two = dose(tricat, 2024, photo: page)
        var phone = phone(records([one, two]), for: one.id)
        #expect(phone.state.isOpen && phone.state.dose == one.id)
        phone.send(.cut)
        #expect(phone.state.isBusy)
        while !phone.waiting.isEmpty { phone.answer() }
        let sticker = try #require(phone.shown)
        #expect(phone.records.doses[one.id]?.photo == sticker && phone.records.doses[two.id]?.photo == page && phone.files == [sticker])
        #expect(phone.records.booklet[page]?.isDone == false && phone.records.booklet.count == 3 && !phone.state.isOpen, "the page stays, with its other dose")
        var expected = one
        expected.photo = sticker
        #expect(phone.records.doses[one.id] == expected, "nothing else about the dose changes")
    }

    /// Otherwise the due list would go on asking for the dates of a page that has been typed in.
    @Test func aPageWithNothingLeftStopsAsking() throws {
        let only = dose(rabies, 2022, photo: page)
        var phone = phone(records([only]), for: only.id)
        phone.send(.cut)
        while !phone.waiting.isEmpty { phone.answer() }
        #expect(phone.records.booklet[page].map(phone.records.note) == .done)
    }

    @Test func aStickerWithoutADoseAsksForItsDates() throws {
        var phone = phone(records([]), for: nil)
        phone.send(.cut)
        while !phone.waiting.isEmpty { phone.answer() }
        let sticker = try #require(phone.shown.flatMap { phone.records.booklet[$0] }), page = try #require(phone.records.booklet[page])
        #expect(phone.records.note(on: sticker) == .noDates && phone.records.note(on: page) == .done)
    }

    @Test func onlyADoseThatCanBeOnThePageIsChosen() {
        let mine = dose(rabies, 2022, photo: nil), elsewhere = dose(rabies, 2023, photo: other)
        var phone = phone(records([mine, elsewhere]), for: elsewhere.id)
        #expect(phone.state.dose == nil)
        phone.send(.chose(dose: mine.id))
        phone.send(.chose(dose: UUID()))
        #expect(phone.state.dose == mine.id)
        phone.send(.chose(dose: nil))
        #expect(phone.state.dose == nil)
    }

    /// Whatever fails and whenever the owner closes it: the page stays, and there is never a file without a photo in the booklet or the other way round.
    @Test(arguments: 0..<200) func nothingIsLostOrLeftBehind(seed: Int) {
        var random = Seeded(seed)
        let doses = [dose(rabies, 2022, photo: page), dose(tricat, 2024, photo: nil)], before = records(doses)
        var phone = Phone(records: before, clock: clock)
        for _ in 0..<40 {
            switch Int.random(in: 0...7, using: &random) {
            case 0: phone.send(.asked(page: page, dose: doses.randomElement(using: &random)?.id))
            case 1: phone.send(.cut)
            case 2: phone.send(.closed)
            case 3: phone.send(.chose(dose: doses.randomElement(using: &random)?.id))
            case 4: for event in [StickerMachine.Event.opened(request: UUID()), .notOpened(request: UUID()), .notKept(UUID()), .stored(UUID()), .notStored(UUID())] { phone.send(event) }
            default: phone.answer(works: Int.random(in: 0...3, using: &random) > 0)
            }
        }
        while !phone.waiting.isEmpty { phone.answer() }
        #expect(!phone.state.isBusy)
        #expect(phone.files == Set(phone.records.booklet.keys).subtracting([page, other]))
        #expect(phone.records.booklet[page] != nil && phone.records.doses.count == before.doses.count)
        #expect(phone.records.doses.values.allSatisfy { dose in dose.photo.map { phone.records.booklet[$0]?.petID == phone.records.items[dose.itemID]?.petID } ?? true })
    }
}
