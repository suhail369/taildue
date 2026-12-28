import Foundation

/// Pets that are due close together, so one trip to the vet could cover them. It holds the dates and nothing else.
/// Whether something can be given earlier or later is for the vet to say, so the app never picks a day.
public struct SharedTrip: Equatable, Sendable {
    /// From the first date to the last, until the owner can change it in Settings.
    public static let usualLimit = 14

    /// By date. A pet can have more than one.
    public let entries: [DueEntry]
    /// The one vet to call. Nil when no usual vet is chosen for any of these pets.
    public let vet: Vet?
    public let first: Day
    public let last: Day

    public var days: Int { first.days(until: last) }
    /// Each pet once, the first one due first.
    public var pets: [Pet] { entries.map(\.pet).reduce(into: []) { list, pet in if !list.contains(where: { $0.id == pet.id }) { list.append(pet) } } }

    fileprivate init(_ entries: [DueEntry], _ vet: Vet?, _ first: Day, _ last: Day) { (self.entries, self.vet, self.first, self.last) = (entries, vet, first, last) }
}

extension DueList {
    /// The nearest trip that could be shared. Nil when the owner has turned this off.
    ///
    /// A pet with a booked visit is left out, because its trip is planned, and so is one whose visit has passed without an answer.
    public func sharedTrip(_ records: Records, today: Day, within limit: Int?) -> SharedTrip? {
        guard let limit else { return nil }
        let planned = Set(entries.filter { $0.plan?.booked != nil }.map(\.pet.id))
        var free = entries.filter { $0.next != nil && !planned.contains($0.pet.id) }, trips: [SharedTrip] = []
        while let trip = DueList.best(of: free, records, today, limit) {
            trips.append(trip)
            let covered = Set(trip.entries.map(\.pet.id))
            free.removeAll { covered.contains($0.pet.id) }
        }
        return trips.min { $0.first < $1.first }
    }

    /// The most pets, then the dates that are closest together, then the earliest.
    private static func best(of entries: [DueEntry], _ records: Records, _ today: Day, _ limit: Int) -> SharedTrip? {
        var best: (trip: SharedTrip, order: (Int, Int, Day, String))?
        for vet in Set(entries.map { records.usualVet(of: $0.pet)?.id }) {
            // Two vets are two trips. A pet without a usual vet can go along with any other.
            let same = entries.filter { [vet, nil].contains(records.usualVet(of: $0.pet)?.id) }
            let days = Set(same.compactMap(\.next)).sorted()
            // Nobody books a visit months ahead, so the first date has to be near.
            for first in days where today.days(until: first) <= 30 {
                for last in days where last >= first && first.days(until: last) <= limit {
                    let pets = Set(same.filter { first <= $0.next! && $0.next! <= last }.map(\.pet.id))
                    let order = (-pets.count, first.days(until: last), first, vet?.uuidString ?? "")
                    guard pets.count > 1, best.map({ order < $0.order }) ?? true else { continue }
                    best = (whole(same.filter { pets.contains($0.pet.id) }, from: first, to: last, limit, vet.flatMap { records.vets[$0] }), order)
                }
            }
        }
        return best?.trip
    }

    /// With everything else of these pets that still fits, so nobody has to go twice. What is due first comes first.
    private static func whole(_ entries: [DueEntry], from first: Day, to last: Day, _ limit: Int, _ vet: Vet?) -> SharedTrip {
        let start = entries.compactMap(\.next).filter { $0.days(until: last) <= limit }.min() ?? first
        let covered = entries.filter { (0...limit).contains(start.days(until: $0.next!)) }
        return SharedTrip(covered, vet, start, covered.compactMap(\.next).max() ?? last)
    }
}
