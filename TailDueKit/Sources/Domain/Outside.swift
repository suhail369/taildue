import Foundation

/// Everything the app needs from outside. Tests pass in their own.

public protocol RecordStore: Sendable {
    func load() async throws -> Records
    /// All of the changes are kept, or none of them.
    func save(_ changes: [Records.Change]) async throws
}

/// Half-finished additions, one per pet, so closing the app halfway loses nothing.
public protocol DraftStore: Sendable {
    func load() -> [UUID: AddMachine.State]
    func save(_ drafts: [UUID: AddMachine.State])
}

public enum ReminderPermission: Equatable, Sendable { case notAsked, on, off }

public struct Notice: Equatable, Sendable {
    public let day: Day
    public let hour: Int
    public let title: String
    public let body: String

    public init(day: Day, hour: Int, title: String, body: String) {
        self.day = day
        self.hour = hour
        self.title = title
        self.body = body
    }
}

public protocol ReminderCenter: Sendable {
    /// The most reminders the phone keeps waiting for one app.
    var limit: Int { get }
    func permission() async -> ReminderPermission
    func ask() async -> ReminderPermission
    func replaceAll(with notices: [Notice]) async
}

public protocol Preferences: Sendable {
    /// The owner said yes or "Not now" once. The app does not offer again after every dose.
    var reminderOfferAnswered: Bool { get nonmutating set }
}

public struct AppClock: Sendable {
    public var now: @Sendable () -> Date
    public var timeZone: @Sendable () -> TimeZone
    public var newID: @Sendable () -> UUID

    public init(now: @escaping @Sendable () -> Date, timeZone: @escaping @Sendable () -> TimeZone, newID: @escaping @Sendable () -> UUID) {
        self.now = now
        self.timeZone = timeZone
        self.newID = newID
    }

    public var today: Day { Day(now(), in: timeZone()) }
}
