import Foundation

/// Sharing a card as a PDF. The owner sees the real pages first, and only those are sent.
///
///     drawing ──▶ ready ──▶ writing the file ──▶ handing it over
///        ▲          │                                  │
///        └──────────┴──── a switch, or the next time ◀─┘
public struct CardShare: Equatable, Sendable {
    public enum Work: Equatable, Sendable { case idle, drawing(UUID), writing(UUID), handing(URL), failed }

    public enum Event: Equatable, Sendable {
        case opened
        case changed(VaccineCard.Extras)
        case drawn(Data, request: UUID), notDrawn(request: UUID)
        case share
        case written(URL, request: UUID), notWritten(request: UUID)
        /// The phone's own list of places has closed. It does not say who got the PDF.
        case handedOver
    }

    public enum Effect: Equatable, Sendable {
        case draw(VaccineCard.Extras, request: UUID)
        case write(Data, request: UUID)
    }

    public private(set) var extras = VaccineCard.Extras()
    /// The last one that was drawn. While a new one is being drawn it is still on the screen, but cannot be sent.
    public private(set) var pdf: Data?
    public private(set) var work = Work.idle

    public init() {}

    public var canShare: Bool { pdf != nil && (work == .idle || work == .failed) }

    public mutating func handle(_ event: Event, newID: () -> UUID) -> Effect? {
        switch (event, work) {
        case (.opened, .idle), (.opened, .failed): return draw(newID())
        case (.changed(let new), .idle), (.changed(let new), .drawing), (.changed(let new), .failed):
            guard new != extras else { return nil }
            extras = new
            return draw(newID())
        case (.drawn(let new, let request), .drawing(let asked)) where request == asked: (pdf, work) = (new, .idle)
        case (.notDrawn(let request), .drawing(let asked)) where request == asked: (pdf, work) = (nil, .failed)
        case (.share, _):
            guard canShare, let pdf else { return nil }
            let request = newID()
            work = .writing(request)
            return .write(pdf, request: request)
        case (.written(let file, let request), .writing(let asked)) where request == asked: work = .handing(file)
        case (.notWritten(let request), .writing(let asked)) where request == asked: work = .failed
        case (.handedOver, .handing):
            work = .idle
            // One yes is not a yes for the next person.
            guard extras.vetPhone else { return nil }
            extras.vetPhone = false
            return draw(newID())
        default: break
        }
        return nil
    }

    private mutating func draw(_ request: UUID) -> Effect {
        work = .drawing(request)
        return .draw(extras, request: request)
    }
}
