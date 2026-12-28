import Domain
import Foundation
import Testing

struct SharedTripTests {
    struct Example: Decodable {
        struct Animal: Decodable { let name: String, vet: String?, archived: Day?, due: [String: Day?], booked: [String: Day]?, licence: Day? }
        let why: String, today: Day, limit: Int?, pets: [Animal], trip: [String]?, days: Int?, vet: String?
    }

    func words(_ trip: SharedTrip) -> [String] { trip.entries.map { "\($0.pet.name) \($0.item.name) \($0.next!.iso)" } }

    @Test func petsDueCloseTogether() throws {
        for example in try SharedCases.read("shared-trips", as: Example.self) {
            var records = Records(), vets: [String: Vet] = [:]
            for animal in example.pets {
                if let name = animal.vet, vets[name] == nil { vets[name] = Vet(id: UUID(), name: name) }
                let vet = animal.vet.flatMap { vets[$0]?.id }
                let pet = Pet(id: UUID(), name: animal.name, kind: .dog, tint: .sky, archived: animal.archived, added: .distantPast, vets: Set([vet].compactMap(\.self)), usualVet: vet)
                records.apply(vets.values.map { .saveVet($0) } + [.savePet(pet)])
                if let end = animal.licence { records.apply([.saveItem(TrackedItem(id: UUID(), petID: pet.id, kind: .licence, name: "", firstDue: end))]) }
                for (name, due) in animal.due {
                    let item = TrackedItem(id: UUID(), petID: pet.id, kind: .vaccine, name: name, firstDue: due)
                    records.apply([.saveItem(item)])
                    if let day = animal.booked?[name] { records.apply([records.booking(item.id, on: day)]) }
                }
            }
            let list = DueList(records, today: example.today), trip = list.sharedTrip(records, today: example.today, within: example.limit ?? AppSettings().trip.days)
            #expect(trip.map(words) == example.trip, "\(example.why)")
            #expect(trip?.days == example.days && trip?.vet?.name == example.vet, "\(example.why)")
            #expect(list.sharedTrip(records, today: example.today, within: nil) == nil, "turned off")
        }
    }

    /// Whatever an owner has recorded: a trip keeps every promise the card makes, and a pair that is close enough is never missed.
    @Test func everyTripIsPossible() {
        let today = Day(2026, 12, 28)
        var random = Seeded(7), said = 0
        for _ in 0..<2_000 {
            let limit = [7, 14, 30].randomElement(using: &random)!, vets = (0..<2).map { Vet(id: UUID(), name: "Vet \($0)") }
            var records = Records(pets: [], items: [], doses: [], vets: vets)
            for index in 0..<Int.random(in: 1...6, using: &random) {
                let vet = [nil, vets[0].id, vets[0].id, vets[1].id].randomElement(using: &random)!
                let pet = Pet(id: UUID(), name: "Pet \(index)", kind: .cat, tint: .rose, archived: Int.random(in: 0..<8, using: &random) == 0 ? today : nil, added: .distantPast, usualVet: vet)
                records.apply([.savePet(pet)])
                for number in 0..<Int.random(in: 0...3, using: &random) {
                    let item = TrackedItem(id: UUID(), petID: pet.id, kind: Int.random(in: 0..<6, using: &random) == 0 ? .licence : .vaccine, name: "\(number)", firstDue: Int.random(in: 0..<6, using: &random) == 0 ? nil : today.adding(days: .random(in: -40...70, using: &random)))
                    records.apply([.saveItem(item)])
                    if Int.random(in: 0..<8, using: &random) == 0 { records.apply([records.booking(item.id, on: today.adding(days: .random(in: -3...20, using: &random)))]) }
                }
            }
            let list = DueList(records, today: today), trip = list.sharedTrip(records, today: today, within: limit)
            let busy = Set(list.entries.filter { $0.plan?.booked != nil }.map(\.pet.id)), free = list.entries.filter { $0.next != nil && !$0.item.isLicence && !busy.contains($0.pet.id) }
            guard let trip else {
                let pair = free.contains { one in free.contains { other in
                    let vets = Set([one.pet.usualVet, other.pet.usualVet].compactMap(\.self))
                    return one.pet.id != other.pet.id && vets.count < 2 && today.days(until: one.next!) <= 30 && (0...limit).contains(one.next!.days(until: other.next!))
                } }
                #expect(!pair)
                continue
            }
            said += 1
            #expect(trip.pets.count > 1 && trip.entries.map(\.next) == trip.entries.map(\.next).sorted { $0! < $1! })
            #expect(trip.entries.first?.next == trip.first && trip.entries.last?.next == trip.last && (0...limit).contains(trip.days))
            #expect(today.days(until: trip.first) <= 30 && trip.entries.allSatisfy(free.contains))
            #expect(Set(trip.pets.compactMap(\.usualVet)) == Set([trip.vet?.id].compactMap(\.self)))
            #expect(trip == DueList(records, today: today).sharedTrip(records, today: today, within: limit), "the same every time")
        }
        #expect(said > 300)
    }
}
