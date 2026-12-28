/// The file of one day in the backup folder, such as "2026-12-28 TailDue.json".
///
/// The date comes first, because file lists cut long names in the middle.
public struct BackupName: Hashable, Comparable, Sendable {
    public let day: Day
    /// Above 1 only when the folder already had a file of that day that must stay.
    public let number: Int

    public init(day: Day, number: Int = 1) { (self.day, self.number) = (day, number) }

    /// Nil for a file that has another name, so the app never touches it.
    public init?(file: String) {
        guard let day = Day(iso: String(file.prefix(10))) else { return nil }
        let rest = file.dropFirst(10)
        let number = rest == " TailDue.json" ? 1 : rest.hasPrefix(" TailDue (") && rest.hasSuffix(").json") ? Int(rest.dropFirst(10).dropLast(6)) : nil
        guard let number, number > 0 else { return nil }
        self.init(day: day, number: number)
        guard self.file == file else { return nil }
    }

    public var file: String { "\(day.iso) TailDue\(number == 1 ? "" : " (\(number))").json" }

    public static func < (a: BackupName, b: BackupName) -> Bool { (a.day, a.number) < (b.day, b.number) }

    /// The name for a copy made on `day`. Only takes the place of `last`, the one this app wrote before. Any other file of that day may hold more, so it stays.
    public static func next(on day: Day, replacing last: String?, taken: Set<String>) -> BackupName {
        if let last = last.flatMap(BackupName.init(file:)), last.day == day { return last }
        var name = BackupName(day: day)
        while taken.contains(name.file) { name = BackupName(day: day, number: name.number + 1) }
        return name
    }

    /// Copies older than the newest 30 days that have one. Weeks without a change take nothing away.
    public static func tooOld(in files: Set<String>) -> [BackupName] {
        let names = files.compactMap(BackupName.init(file:))
        let kept = Set(Set(names.map(\.day)).sorted(by: >).prefix(30))
        return names.filter { !kept.contains($0.day) }.sorted()
    }
}
