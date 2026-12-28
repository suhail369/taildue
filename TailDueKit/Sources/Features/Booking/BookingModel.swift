import DesignSystem
import Domain
import Foundation
import Observation
import SwiftUI

/// Carries out what `BookingMachine` decides.
@Observable public final class BookingModel: Identifiable {
    private(set) var state: BookingMachine.State
    let app: AppModel
    @ObservationIgnored private var undo: [Records.Change] = []

    init(_ start: BookingMachine.State, app: AppModel) { (state, self.app) = (start, app) }

    var entries: [DueEntry] { app.list.entries.filter { state.items.contains($0.id) } }
    var chosen: [DueEntry] { entries.filter { state.chosen.contains($0.id) } }
    /// Who is called about it. One call can be about several pets, of which some have no usual vet.
    var vet: Vet? { chosen.lazy.compactMap { [app] in app.records.usualVet(of: $0.pet) }.first }
    /// Such as "Rabies for Bruno and Deworming for Mithu".
    var about: Text { Text(verbatim: chosen.map { String(localized: "\($0.item.title) for \($0.pet.name)") }.formatted(.list(type: .and))) }

    func send(_ event: BookingMachine.Event) {
        let (next, effects) = BookingMachine.handle(event, in: state, context: .init(clock: app.clock, records: app.records))
        state = next
        for effect in effects {
            switch effect {
            case .dial(_, let request):
                let number = vet?.call?.dial
                Task { send(.callAnswered(request, isPossible: number == nil ? false : await PhoneApps.call(number!))) }
            case .store(let changes, let request):
                undo = app.records.undo(of: changes)
                Task {
                    do {
                        try await app.save(changes)
                        send(.stored(request))
                    } catch { send(.notStored(request)) }
                }
            case .record(let items):
                // Waits until this sheet has closed.
                let entries = app.list.entries.filter { items.contains($0.id) }
                if case .overview = state.step, let entry = entries.first { app.record(entry) } else { app.record(entries) }
                close()
            case .tell(let news): app.tell(app.words(for: news), undo: undo)
            case .close: close()
            }
        }
    }

    private func close() { if app.booking === self { app.booking = nil } }
}

private extension AppModel {
    /// Promises a reminder only when the phone will really give one.
    func words(for news: BookingMachine.News) -> String {
        switch news {
        case .booked(let day): String(localized: "Booked for \(day.visit)")
        case .tomorrow: permission == .on ? String(localized: "We’ll remind you tomorrow at \(usualHour)") : String(localized: "It stays on the list. Reminders are off.")
        }
    }
}

extension AppModel {
    func openVisit(for entry: DueEntry) { booking = BookingModel(BookingMachine.overview(of: [entry.id]), app: self) }

    /// "Booked for…" on the pet's page, for a visit that was not booked by a call from here.
    func pickVisitDay(for item: TrackedItem) { booking = BookingModel(BookingMachine.reply(.book, about: [item.id]), app: self) }

    func callToBook(_ entry: DueEntry) {
        let model = BookingModel(BookingMachine.overview(of: [entry.id]), app: self)
        booking = model
        model.send(.call([entry.id]))
    }

    /// One call about everything on the card.
    func callToBook(_ trip: SharedTrip) {
        let items = trip.entries.map(\.id), model = BookingModel(BookingMachine.overview(of: items), app: self)
        booking = model
        model.send(.call(items))
    }

    func pickVisitDay(for trip: SharedTrip) { booking = BookingModel(BookingMachine.trip(trip.entries.map(\.id)), app: self) }
}

extension AppModel {
    /// Answered on the due list itself, without opening the sheet. If it cannot be stored, the question stays.
    func notGiven(_ entry: DueEntry) {
        Task { try? await save([records.booking(entry.id, on: nil)], telling: String(localized: "\(entry.item.title) stays on the list")) }
    }
}
