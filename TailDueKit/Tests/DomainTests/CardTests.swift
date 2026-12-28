import Domain
import Foundation
import Testing

struct CardTests {
    struct Example: Decodable {
        struct Item: Decodable { let kind: TrackedItem.Kind, name: String?, firstDue: Day?, doses: [Given]? }
        struct Given: Decodable { let given: Day, next: Day?, photo: String? }
        struct Line: Decodable { let item: String, given: Day?, due: Day?, wasDue: Day?, nothingComing: Bool? }
        let why: String, today: Day, archived: Day?, withLicence: Bool?, items: [Item], lines: [Line]?, photos: [[String]]
    }

    let today = Day(2026, 12, 28)

    func title(_ item: TrackedItem) -> String { item.name.isEmpty ? item.kind.rawValue : item.name }

    // MARK: Shared with Android

    @Test func aCardSaysWhatWasRecorded() throws {
        for example in try SharedCases.read("vaccination-cards", as: Example.self) {
            let pet = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, archived: example.archived, added: .distantPast)
            var items: [TrackedItem] = [], doses: [Dose] = [], photos: [String: BookletPhoto] = [:]
            for typed in example.items {
                let item = TrackedItem(id: UUID(), petID: pet.id, kind: typed.kind, name: typed.name ?? "", firstDue: typed.firstDue)
                items.append(item)
                for (index, dose) in (typed.doses ?? []).enumerated() {
                    if let name = dose.photo, photos[name] == nil { photos[name] = BookletPhoto(id: UUID(), petID: pet.id, added: .distantPast) }
                    doses.append(Dose(id: UUID(), itemID: item.id, given: dose.given, nextDue: dose.next, recorded: Date(timeIntervalSince1970: Double(index)), photo: dose.photo.flatMap { photos[$0]?.id }))
                }
            }
            var extras = VaccineCard.Extras()
            extras.licence = example.withLicence ?? false
            let card = VaccineCard(of: pet, in: Records(pets: [pet], items: items, doses: doses, booklet: Array(photos.values)), on: example.today, with: extras)
            guard let expected = example.lines else {
                #expect(card == nil, "\(example.why)")
                continue
            }
            let lines = try #require(card).lines
            #expect(lines.map { title($0.item) } == expected.map(\.item), "\(example.why)")
            #expect(lines.map { $0.dose?.given } == expected.map(\.given), "\(example.why)")
            #expect(lines.map(\.next) == expected.map { $0.nothingComing == true ? nil : $0.due.map { .due($0) } ?? $0.wasDue.map { .wasDue($0) } ?? .notEntered }, "\(example.why)")
            #expect(card?.photos.map { $0.lines.map { title($0.item) } } == example.photos, "\(example.why)")
        }
    }

    // MARK: What is left out

    @Test func theVetsNumberIsOnlyThereWhenItIsAskedFor() throws {
        let vet = Vet(id: UUID(), name: "Dr Mehta", clinic: "City Pet Clinic", phones: [.init("+91 98765 43210")])
        let pet = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast, vets: [vet.id], usualVet: vet.id)
        let photo = BookletPhoto(id: UUID(), petID: pet.id, added: .distantPast), item = TrackedItem(id: UUID(), petID: pet.id, kind: .vaccine, name: "Rabies")
        let records = Records(pets: [pet], items: [item], doses: [Dose(id: UUID(), itemID: item.id, given: today, nextDue: nil, recorded: .distantPast, photo: photo.id)], booklet: [photo], vets: [vet])
        let usual = try #require(VaccineCard(of: pet, in: records, on: today)?.vet)
        #expect(usual.name == "Dr Mehta" && usual.place == "City Pet Clinic" && usual.phone == nil)
        var extras = VaccineCard.Extras()
        (extras.photos, extras.vetPhone) = (false, true)
        let card = try #require(VaccineCard(of: pet, in: records, on: today, with: extras))
        #expect(card.vet?.phone == "+91 98765 43210" && card.photos.isEmpty)
    }

    // MARK: Pages

    /// Nothing is lost, doubled, on top of something else or below the end of a page.
    @Test func everyPageIsInOrder() {
        var random = SystemRandomNumberGenerator()
        for _ in 0..<3_000 {
            func some(_ most: Int, _ heights: ClosedRange<Double>) -> [Double] { (0..<Int.random(in: 0...most, using: &random)).map { _ in Double.random(in: heights, using: &random) } }
            let room = 740.0
            let heights = CardLayout.Heights(head: .random(in: 60...180), title: 50, allergies: some(8, 20...150), tableHead: 24, lines: some(40, 25...100) + [30], vet: Bool.random() ? 40 : nil, photosOn: 30, photoRows: some(6, 180...330))
            func height(_ block: CardLayout.Block) -> Double {
                switch block {
                case .head: heights.head
                case .title: heights.title
                case .allergy(let index): heights.allergies[index]
                case .tableHead: heights.tableHead
                case .line(let index): heights.lines[index]
                case .vet: heights.vet!
                case .photosOn: heights.photosOn
                case .photoRow(let index): heights.photoRows[index]
                }
            }
            let pages = CardLayout(heights, room: room).pages
            var facts: [CardLayout.Block] = []
            for (number, page) in pages.enumerated() {
                #expect(page.first?.block == (number == 0 ? .head : .title) && page.count > 1)
                var bottom = 0.0
                for spot in page {
                    #expect(spot.top == bottom)
                    bottom = spot.top + height(spot.block)
                }
                #expect(bottom <= room)
                let line = page.firstIndex { if case .line = $0.block { true } else { false } }
                #expect(page.filter { $0.block == .tableHead }.count == (line == nil ? 0 : 1) && line.map { page[$0 - 1].block == .tableHead } ?? true)
                for case .photosOn(let other) in page.map(\.block) { #expect(pages[other - 1][1].block == .photoRow(0) && other == number + 2) }
                facts += page.map(\.block).filter { ![.head, .title, .tableHead].contains($0) }
            }
            let expected = heights.allergies.indices.map(CardLayout.Block.allergy) + heights.lines.indices.map(CardLayout.Block.line) + (heights.vet == nil ? [] : [.vet]) + heights.photoRows.indices.map(CardLayout.Block.photoRow)
            #expect(facts.filter { if case .photosOn = $0 { false } else { true } } == expected)
        }
    }

    @Test func photosStandBelowTheFactsWhenThereIsRoom() {
        func pages(lines: Int, photoRows: Int) -> [[CardLayout.Spot]] {
            CardLayout(.init(head: 100, title: 50, allergies: [30], tableHead: 24, lines: Array(repeating: 40, count: lines), vet: 30, photosOn: 30, photoRows: Array(repeating: 200, count: photoRows)), room: 740).pages
        }
        #expect(pages(lines: 4, photoRows: 1).count == 1)
        #expect(pages(lines: 3, photoRows: 2).count == 1)
        let two = pages(lines: 9, photoRows: 2)
        #expect(two.count == 2 && two[0].last?.block == .photosOn(page: 2) && two[1].map(\.block) == [.title, .photoRow(0), .photoRow(1)])
    }

    // MARK: Sharing

    func share(_ events: (UUID) -> [CardShare.Event]) -> (CardShare, [CardShare.Effect]) {
        let id = UUID()
        var share = CardShare(), effects: [CardShare.Effect] = []
        for event in events(id) { if let effect = share.handle(event, newID: { id }) { effects.append(effect) } }
        return (share, effects)
    }

    let pdf = Data("%PDF".utf8), file = URL(filePath: "/tmp/Bruno.pdf")

    @Test func thePagesOnTheScreenAreThePagesThatAreSent() {
        let (share, effects) = share { [.opened, .share, .drawn(pdf, request: $0), .share, .share, .written(file, request: $0), .share] }
        #expect(share.work == .handing(file))
        guard effects.count == 2, case .draw(let extras, _) = effects[0], case .write(pdf, _) = effects[1] else { Issue.record("one drawing, one file"); return }
        #expect(extras == .init())
    }

    /// A quick owner can use a switch twice before the first drawing is done.
    @Test func aLateDrawingIsNotShown() {
        let first = UUID(), second = UUID()
        var share = CardShare(), extras = VaccineCard.Extras()
        _ = share.handle(.opened) { first }
        extras.vetPhone = true
        #expect(share.handle(.changed(extras)) { second } == .draw(extras, request: second))
        #expect(share.handle(.changed(extras)) { UUID() } == nil)
        _ = share.handle(.drawn(pdf, request: first)) { UUID() }
        #expect(share.pdf == nil && !share.canShare)
        _ = share.handle(.drawn(pdf, request: second)) { UUID() }
        #expect(share.pdf == pdf && share.canShare)
    }

    @Test func theNumberIsLeftOutAgainTheNextTime() {
        var extras = VaccineCard.Extras()
        (extras.vetPhone, extras.licence, extras.photos) = (true, true, false)
        let (share, effects) = share { [.opened, .drawn(pdf, request: $0), .changed(extras), .drawn(pdf, request: $0), .share, .written(file, request: $0), .changed(.init()), .handedOver] }
        (extras.vetPhone, extras.licence) = (false, false)
        #expect(share.extras == extras && !share.canShare, "a new one is drawn first")
        #expect(effects.last.map { if case .draw(extras, _) = $0 { true } else { false } } == true)
    }

    @Test func whatFailsCanBeTriedAgain() {
        var (share, _) = share { [.opened, .drawn(pdf, request: $0), .share, .notWritten(request: $0)] }
        #expect(share.work == .failed && share.canShare)
        #expect(share.handle(.share) { UUID() } != nil)
        (share, _) = self.share { [.opened, .notDrawn(request: $0)] }
        #expect(share.work == .failed && !share.canShare)
        #expect(share.handle(.opened) { UUID() } != nil)
    }

    @Test func anyNameBecomesAFileName() {
        #expect(FileName.part("Bruno") == "Bruno")
        #expect(FileName.part(" Tom/Jerry: \"the\nbest\" ") == "Tom-Jerry- -the-best-")
        #expect(FileName.part("..hidden") == "hidden")
        #expect(FileName.part("...") == "-" && FileName.part("/") == "-")
        #expect(FileName.part("महाराजा शेरू सिंह") == "महाराजा शेरू सिंह")
        #expect(FileName.part("क्‍ष 👩‍⚕️") == "क्‍ष 👩‍⚕️", "the sign that joins letters stays")
        for name in [String(repeating: "महाराजा ", count: 60), String(repeating: "👨‍👩‍👧‍👦", count: 40)] {
            let part = FileName.part(name)
            #expect(part.utf8.count <= 120 && name.hasPrefix(part) && part.count > 3)
        }
    }
}
