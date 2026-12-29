import Foundation

/// What the owner said about the next dose of one item, on top of its date: the visit is booked, or "remind me later".
///
/// It is about one coming dose. Recording that dose ends it, and taking the dose back brings it to life again.
public struct VisitPlan: Hashable, Codable, Sendable {
    public let itemID: UUID
    /// The newest dose at that moment, if there was one.
    public let after: UUID?
    /// The day of the visit.
    public var booked: Day?
    /// The next reminder comes on this day and not before, except on the morning of a booked visit.
    public var again: Day?

    public init(itemID: UUID, after: UUID?, booked: Day? = nil, again: Day? = nil) {
        (self.itemID, self.after, self.booked, self.again) = (itemID, after, booked, again)
    }
}

extension Records {
    /// Empty once the dose it was about is recorded.
    public func plan(of item: UUID) -> VisitPlan? {
        guard let plan = plans[item], plan.after == doses(of: item).first?.id else { return nil }
        return plan
    }

    /// Booked, or not booked any more. Either way an earlier "remind me later" is over.
    public func booking(_ item: UUID, on day: Day?) -> Change {
        .savePlan(VisitPlan(itemID: item, after: doses(of: item).first?.id, booked: day))
    }

    public func reminding(_ item: UUID, on day: Day) -> Change {
        var plan = plan(of: item) ?? VisitPlan(itemID: item, after: doses(of: item).first?.id)
        plan.again = day
        return .savePlan(plan)
    }
}
