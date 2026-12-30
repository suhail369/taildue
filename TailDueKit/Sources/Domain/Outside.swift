import Foundation

/// Everything the app needs from outside. Tests pass in their own.

public protocol RecordStore: Sendable {
    func load() async throws -> Records
    /// All of the changes are kept, or none of them.
    func save(_ changes: [Records.Change]) async throws
}

/// Half-finished additions, one per pet, and half-finished visits, so closing the app halfway loses nothing.
public protocol DraftStore: Sendable {
    func load() -> [UUID: AddMachine.State]
    func save(_ drafts: [UUID: AddMachine.State])
    func loadVisits() -> [VisitMachine.State]
    func save(visits: [VisitMachine.State])
}

/// Of a pet, only the part the owner chose is kept. A page is kept whole and with more detail, because its batch numbers have to stay readable.
public enum PhotoUse: Sendable { case pet(PhotoCrop), booklet, sticker(StickerCut) }

/// Photos are files beside the records, which hold only their names.
public protocol PhotoStore: Sendable {
    /// Keeps a smaller copy without hidden details, such as the place where the picture was taken.
    func keep(_ picture: Data, as id: UUID, for use: PhotoUse) async throws
    func picture(_ id: UUID) async -> Data?
    func remove(_ id: UUID) async
    /// Clears out photos that were chosen but never saved.
    func removeAll(except used: Set<UUID>) async
}

/// Files that are only there while the owner sends them somewhere.
public protocol SharedFiles: Sendable {
    /// Takes the place of the one before it.
    func write(_ file: Data, named name: String) async throws -> URL
    func removeAll() async
}

public enum CameraPermission: Equatable, Sendable {
    case notAsked, on, off
    /// By Screen Time or a company that manages the phone. The owner cannot change it.
    case blocked
}

/// Whether the camera may be used. The camera on the screen is the phone's own.
public protocol CameraAccess: Sendable {
    /// A simulator has none.
    var isThere: Bool { get }
    /// Whether the phone can cut out and straighten pages of paper.
    @MainActor var canScan: Bool { get }
    func permission() -> CameraPermission
    /// Shows the phone's own question, the first time only.
    func ask() async -> CameraPermission
}

public enum ReminderPermission: Equatable, Sendable { case notAsked, on, off }

public struct Notice: Equatable, Sendable {
    public let day: Day
    public let hour: Int
    public let title: String
    public let body: String
    /// The pet, as an image file. Only when the reminder is about one pet.
    public let picture: Data?
    /// What it is about, for its buttons. Empty on the one that only asks to open the app.
    public let items: [UUID]
    public let buttons: ReminderReply.Buttons

    public init(day: Day, hour: Int, title: String, body: String, picture: Data? = nil, items: [UUID] = [], buttons: ReminderReply.Buttons = .dose) {
        self.day = day
        self.hour = hour
        self.title = title
        self.body = body
        self.picture = picture
        self.items = items
        self.buttons = buttons
    }
}

/// What the owner tapped on a reminder. Swiping one away says nothing and changes nothing.
public struct ReminderReply: Equatable, Sendable {
    public enum Action: String, CaseIterable, Sendable {
        case open, given, booked, inAWeek
        /// Only for a city licence.
        case renewed

        /// One reminder can be about a vaccine and a licence at once, and then a button answers only for what it fits.
        public func fits(_ item: TrackedItem) -> Bool {
            switch self {
            case .open, .inAWeek: true
            case .given, .booked: !item.isLicence
            case .renewed: item.isLicence
            }
        }
    }

    /// The buttons a reminder comes with. The phone wants to know each set beforehand, by name.
    public enum Buttons: String, CaseIterable, Sendable {
        case dose = "due", licence

        public var actions: [Action] { self == .dose ? [.given, .booked, .inAWeek] : [.renewed, .inAWeek] }
    }

    public let action: Action
    public let items: [UUID]

    public init(_ action: Action, about items: [UUID]) { (self.action, self.items) = (action, items) }
}

public protocol ReminderCenter: Sendable {
    /// The most reminders the phone keeps waiting for one app.
    var limit: Int { get }
    func permission() async -> ReminderPermission
    func ask() async -> ReminderPermission
    func replaceAll(with notices: [Notice]) async
    /// The words on the buttons, at launch and when the language changes.
    @MainActor func name(buttons titles: [ReminderReply.Action: String])
    /// Called once at launch, because a tap on a reminder can start the app.
    @MainActor func listen(answer: @escaping @MainActor @Sendable (ReminderReply) async -> Void)
}

public protocol Preferences: Sendable {
    /// The owner said yes or "Not now" once. The app does not offer again after every dose.
    var reminderOfferAnswered: Bool { get nonmutating set }
    /// The same for the question about a backup folder.
    var backupOfferAnswered: Bool { get nonmutating set }
    var backup: BackupMachine.State { get nonmutating set }
    var settings: AppSettings { get nonmutating set }
    /// The language the owner chose for this app alone. Nil follows the phone.
    var language: AppLanguage? { get nonmutating set }
    /// The one the app speaks, chosen or not.
    var spoken: AppLanguage { get }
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
