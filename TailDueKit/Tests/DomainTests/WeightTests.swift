@testable import Domain
import Foundation
import Testing

struct WeightTests {
    struct Check: Decodable { let why: String, before: Int, grams: Int, day: Day, born: Birth?, asks: Bool }
    struct Typing: Decodable { let why: String, was: String, new: String, unit: WeightUnit, point: String, text: String, grams: Int? }
    struct Graph: Decodable {
        struct Entry: Decodable {
            let day: Day, grams: Int
            init(from decoder: any Decoder) throws {
                var list = try decoder.unkeyedContainer()
                (day, grams) = (try list.decode(Day.self), try list.decode(Int.self))
            }
        }
        let why: String, today: Day, unit: WeightUnit, weights: [Entry], span: String, shown: Int, marks: [Double], days: [Day], gaps: [Int]
    }

    let pet = Pet(id: UUID(), name: "Mithu", kind: .cat, tint: .rose, added: .distantPast)
    let today = Day(2026, 12, 28)
    let clock = AppClock(now: { Day(2026, 12, 28).date(hour: 12, in: .gmt) }, timeZone: { .gmt }, newID: { UUID() })

    func weight(_ day: Day, _ grams: Int, recorded: Double = 0) -> Weight { Weight(id: UUID(), petID: pet.id, day: day, grams: grams, recorded: Date(timeIntervalSince1970: recorded)) }

    // MARK: Shared with Android

    @Test func onlyASurprisingWeightAsks() throws {
        for example in try SharedCases.read("weight-checks", as: Check.self) {
            #expect(Weight.isSurprising(example.grams, after: example.before, on: example.day, born: example.born) == example.asks, "\(example.why)")
        }
    }

    @Test func theFieldTakesOnlyWhatCanBeAWeight() throws {
        for example in try SharedCases.read("weight-typing", as: Typing.self) {
            let text = example.unit.typed(example.new, after: example.was, separator: example.point)
            #expect(text == example.text && example.unit.grams(in: text) == example.grams, "\(example.why)")
        }
    }

    @Test func theGraphHasTheRightScaleAndDates() throws {
        for example in try SharedCases.read("weight-graphs", as: Graph.self) {
            let all = example.weights.map { weight($0.day, $0.grams) }, span = WeightSpan.shortest(for: all, today: example.today), shown = span.weights(in: all, today: example.today)
            let graph = try #require(WeightGraph(shown, span: span, today: example.today, unit: example.unit))
            #expect(span.rawValue == example.span && shown.count == example.shown, "\(example.why)")
            #expect(graph.marks.map(\.amount) == example.marks.map { Decimal(Int(($0 * 1000).rounded())) / 1000 }, "\(example.why)")
            #expect(graph.dayMarks.map(\.day) == example.days, "\(example.why)")
            #expect(graph.points.indices.filter { graph.points[$0].isAfterGap } == example.gaps, "\(example.why)")
        }
    }

    // MARK: Units

    /// What was typed is what is shown, in both units.
    @Test func everyWeightComesBackAsItWasTyped() {
        for unit in WeightUnit.allCases {
            let step = unit == .kg ? 1 : 10
            for thousandths in stride(from: step, to: 60_000, by: step) {
                let typed = NSDecimalNumber(decimal: Decimal(thousandths) / 1000).stringValue
                let grams = unit.grams(in: typed)
                #expect(grams.map { unit.text($0, separator: ".") } == typed)
            }
        }
    }

    // MARK: Graph

    @Test func everythingStaysInsideTheGraph() throws {
        var random = Seeded(7)
        for _ in 0..<2_000 {
            let light = Int.random(in: 1...600_000, using: &random)
            let all = (0..<Int.random(in: 2...30, using: &random)).map { _ in weight(today.adding(days: -Int.random(in: 0...Int.random(in: 0...6_000, using: &random), using: &random)), Int.random(in: light...light * 2, using: &random)) }
                .sorted { $0.day < $1.day }
            for span in WeightSpan.allCases {
                guard let graph = WeightGraph(span.weights(in: all, today: today), span: span, today: today, unit: .kg) else { continue }
                #expect(graph.points.allSatisfy { (0...1).contains($0.x) && (0...1).contains($0.y) } && graph.dayMarks.allSatisfy { (0...1).contains($0.x) })
                #expect((2...5).contains(graph.marks.count) && (1...7).contains(graph.dayMarks.count))
                #expect(Set(graph.dayMarks.map(\.day)).count == graph.dayMarks.count)
            }
        }
    }

    @Test func aTapFindsTheNearestPoint() throws {
        let graph = try #require(WeightGraph([weight(Day(2026, 9, 28), 4000), weight(Day(2026, 11, 13), 4100), weight(today, 4200)], span: .threeMonths, today: today, unit: .kg))
        #expect([-0.2, 0, 0.2, 0.3, 0.7, 0.8, 1, 1.4].map(graph.point) == [0, 0, 0, 1, 1, 2, 2, 2])
    }

    /// Both are in the list and on the graph, one above the other.
    @Test func twoWeightsOfOneDayCanBothBeTapped() throws {
        let graph = try #require(WeightGraph([weight(today, 4200), weight(today, 4300)], span: .all, today: today, unit: .kg))
        #expect(graph.points.map(\.x) == [1, 1] && graph.points[0].y < graph.points[1].y)
        #expect(graph.point(at: 0.9) == 0 && graph.point(at: 1) == 1)
        #expect(graph.dayMarks.map(\.day) == [today])
    }

    @Test func oneWeightIsNotAGraph() {
        #expect(WeightGraph([weight(today, 4200)], span: .all, today: today, unit: .kg) == nil)
        #expect(WeightSpan.shortest(for: [], today: today) == .all)
    }

    /// An old page typed in afterwards must be seen where it lands.
    @Test func theNewWeightIsAlwaysInTheTimeShown() {
        let old = weight(Day(2025, 3, 1), 3000), all = [old, weight(Day(2026, 11, 1), 4100), weight(today, 4200)]
        #expect(WeightSpan.shortest(for: all, today: today) == .threeMonths && WeightSpan.shortest(for: all, today: today, showing: old.id) == .all)
    }

    // MARK: Adding and changing

    func context(_ records: Records) -> WeightMachine.Context { .init(clock: clock, records: records) }

    /// Runs the events and lets storage say yes to everything.
    func run(_ start: WeightMachine.State, _ records: inout Records, _ events: WeightMachine.Event...) -> (WeightMachine.State, WeightMachine.Outcome?) {
        var state = start, outcome: WeightMachine.Outcome?, waiting = events
        while !waiting.isEmpty {
            let (next, effects) = WeightMachine.handle(waiting.removeFirst(), in: state, context: context(records))
            state = next
            for effect in effects {
                switch effect {
                case .store(let changes, let request):
                    records.apply(changes)
                    waiting.insert(.stored(request), at: 0)
                case .finish(let end): outcome = end
                }
            }
        }
        return (state, outcome)
    }

    func new() -> WeightMachine.State { WeightMachine.new(id: UUID(), for: pet.id, today: today, unit: .kg, separator: ".") }

    @Test func aWeightIsSavedForToday() {
        var records = Records(pets: [pet], items: [], doses: [])
        let start = new(), (_, outcome) = run(start, &records, .save, .type("4.2"), .save)
        let saved = Weight(id: start.id, petID: pet.id, day: today, grams: 4200, recorded: clock.now())
        #expect(outcome == .saved(saved) && records.weights(of: pet.id) == [saved], "an empty field cannot be saved")
    }

    @Test func aSurprisingWeightAsksFirst() {
        let before = weight(Day(2026, 11, 28), 4300)
        var records = Records(pets: [pet], items: [], doses: [], weights: [before])
        let (asked, nothing) = run(new(), &records, .type("42"), .save)
        #expect(asked.step == .checking(grams: 42_000, before: before) && nothing == nil && records.weights.count == 1)
        let (back, _) = run(asked, &records, .change)
        #expect(back.step == .form && back.text == "42" && records.weights.count == 1, "the number is still there")
        let (_, outcome) = run(asked, &records, .keep)
        #expect(outcome != nil && records.weights(of: pet.id).map(\.grams) == [4300, 42_000])
    }

    @Test func aKittenMayGrowFast() {
        var kitten = pet
        kitten.birth = .month(8, year: 2026)
        let before = weight(Day(2026, 11, 28), 1000)
        for (typed, asks) in [("1.9", false), ("2.1", true), ("0.6", true)] {
            var records = Records(pets: [kitten], items: [], doses: [], weights: [before])
            #expect((run(new(), &records, .type(typed), .save).1 == nil) == asks, "\(typed) kg")
            records = Records(pets: [pet], items: [], doses: [], weights: [before])
            #expect(run(new(), &records, .type(typed), .save).1 == nil, "without a birthday every one of these is asked about")
        }
    }

    @Test func aWeightIsComparedWithTheOneBeforeItsOwnDay() {
        var records = Records(pets: [pet], items: [], doses: [], weights: [weight(Day(2025, 3, 1), 900), weight(today, 4200)])
        let (state, outcome) = run(new(), &records, .type("1"), .openCalendar, .picked(Day(2025, 3, 20)), .save)
        #expect(outcome != nil && state.isPickingDay, "a kitten's old weight is not compared with the grown cat")
        let (first, _) = run(new(), &records, .type("0.4"), .openCalendar, .picked(Day(2025, 1, 1)), .save)
        #expect(first.step == .form, "nothing came before it")
        let (tomorrow, _) = run(new(), &records, .day(today.adding(days: 1)))
        #expect(tomorrow.day == today)
    }

    @Test func aMistypedWeightIsCorrectedOrDeleted() {
        let wrong = weight(today, 42_000), before = weight(Day(2026, 11, 28), 4300)
        var records = Records(pets: [pet], items: [], doses: [], weights: [before, wrong])
        let start = WeightMachine.change(wrong, unit: .kg, separator: ",")
        #expect(start.text == "42" && !start.isChanged)
        let (_, untouched) = run(start, &records, .save)
        #expect(untouched == .unchanged)
        let (_, saved) = run(start, &records, .type("4.2"), .save)
        var right = wrong
        right.grams = 4200
        #expect(saved == .saved(right) && records.weights(of: pet.id) == [before, right], "it keeps its place and is not doubled")
        let earlier = records, changes = [Records.Change.deleteWeight(wrong.id)]
        let (_, deleted) = run(WeightMachine.change(right, unit: .kg, separator: ","), &records, .delete)
        #expect(deleted == .deleted(right) && records.weights(of: pet.id) == [before])
        records.apply(earlier.undo(of: changes))
        #expect(records == earlier)
    }

    /// 4,309 grams are shown as 9.5 lb, and 9.5 lb read back are 4,309.13.
    @Test func anUntouchedNumberInPoundsKeepsItsGrams() {
        for grams in 4_000..<4_500 {
            let old = weight(today, grams)
            var records = Records(pets: [pet], items: [], doses: [], weights: [old])
            let (_, outcome) = run(WeightMachine.change(old, unit: .lb, separator: "."), &records, .day(today.adding(days: -1)), .save)
            #expect(outcome != nil && records.weights(of: pet.id).map(\.grams) == [grams])
        }
    }

    @Test func aDoubleTapAndALateAnswerChangeNothing() throws {
        let records = Records(pets: [pet], items: [], doses: [])
        let (typed, _) = WeightMachine.handle(.type("4.2"), in: new(), context: context(records))
        let (saving, effects) = WeightMachine.handle(.save, in: typed, context: context(records))
        #expect(effects.count == 1)
        for event in [WeightMachine.Event.save, .type("5"), .delete, .stored(UUID()), .notStored(UUID())] {
            let (same, nothing) = WeightMachine.handle(event, in: saving, context: context(records))
            #expect(same == saving && nothing.isEmpty)
        }
        guard case .store(_, let request) = effects[0] else { Issue.record("nothing was stored"); return }
        let (failed, none) = WeightMachine.handle(.notStored(request), in: saving, context: context(records))
        #expect(failed.work == .failed && failed.text == "4.2" && none.isEmpty)
        #expect(WeightMachine.handle(.save, in: failed, context: context(records)).1.count == 1, "trying again")
    }

    @Test func deletingThePetDeletesItsWeights() {
        var records = Records(pets: [pet], items: [], doses: [], weights: [weight(today, 4200)])
        let before = records, undo = records.undo(of: [.deletePet(pet.id)])
        records.apply([.deletePet(pet.id)])
        #expect(records == Records())
        records.apply(undo)
        #expect(records == before)
    }
}
