import Domain
import Foundation

/// What happens after a tap on a reminder or on one of its buttons. The app may have been started only for this.
extension AppModel {
    func answer(_ reply: ReminderReply) async {
        if phase != .ready { await open() }
        guard phase == .ready else { return }
        // Something may have been recorded, archived or deleted since the reminder was planned.
        let entries = list.entries.filter { reply.items.contains($0.id) && reply.action.fits($0.item) }
        if reply.action == .inAWeek {
            // Nothing is shown. If it cannot be stored, the usual reminders stay as they were.
            if !entries.isEmpty { try? await save(entries.map { records.reminding($0.id, on: today.adding(days: 7)) }) }
            await finishScheduling()
            return
        }
        openNext { [self] in
            place = .due
            switch reply.action {
            case _ where entries.isEmpty, .inAWeek: break
            case .renewed where entries.count == 1: renewLicence(of: entries[0].pet)
            case .open, .renewed: booking = BookingModel(BookingMachine.overview(of: entries.map(\.id)), app: self)
            case .given where entries.count == 1: record(entries)
            case .given: booking = BookingModel(BookingMachine.reply(.record, about: entries.map(\.id)), app: self)
            case .booked: booking = BookingModel(BookingMachine.reply(.book, about: entries.map(\.id)), app: self)
            }
        }
    }
}
