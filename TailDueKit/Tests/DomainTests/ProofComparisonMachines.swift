@testable import Domain
import Foundation

/// Backup and restore, with events in any order, also ones that the screens would never send.
extension ProofComparison {
    /// What the phone holds: nothing, or one of three different sets of records.
    private static let contents: [Records] = [Records()] + (1...3).map { number in
        Records(pets: [Pet(id: id(number), name: "", kind: .cat, tint: .sky, added: Date(timeIntervalSince1970: 0))], items: [], doses: [])
    }

    static func backup(_ random: inout Seeded) -> [String: Any] {
        typealias Machine = BackupMachine
        func roll(_ sides: Int) -> Int { Int.random(in: 0..<sides, using: &random) }
        func folder(_ number: Int) -> Machine.Folder { .init(bookmark: Data([UInt8(number)]), name: "") }
        func number(_ folder: Machine.Folder) -> Int { Int(folder.bookmark[0]) }
        func content(_ fingerprint: String) -> Int { contents.firstIndex { $0.fingerprint == fingerprint }! }
        func text(_ copy: Machine.Copy) -> String { "\(copy.file)/\(content(copy.fingerprint))/\(copy.isKept)" }
        func text(_ job: Machine.Job) -> String { "\(Self.number(job.id))/\(number(job.folder))/\(job.replacing ?? "-")/\(content(job.fingerprint))/\(job.isKept)" }
        var state = Machine.State(), steps: [[Any]] = [], says: [String] = []
        for step in 1...14 {
            let holds = roll(4), need = Machine.Need(day: today, records: contents[holds]), one = roll(3)
            let running: Int = if case .saving(let job) = state.work, roll(4) > 0 { Self.number(job.id) } else { roll(step) }
            let trouble = Machine.Trouble.allCases[roll(4)]
            let event: (Machine.Event, [Any]) = switch step == 1 ? 0 : roll(12) {
            case 0: (.chosen(folder(one), need), ["chosen", one, holds])
            case 1: (.notChosen, ["notChosen"])
            case 2: (.turnedOff, ["turnedOff"])
            case 3, 4: (.asked(need), ["asked", holds])
            case 5:
                if let last = state.last, roll(4) > 0 { (.gone(last, need), ["gone", Int(last.file)!, content(last.fingerprint), last.isKept, holds]) }
                else { (.gone(.init(file: "77", made: .distantPast, fingerprint: contents[1].fingerprint), need), ["gone", 77, 1, false, holds]) }
            case 6...8: (.saved(id(running), file: "\(step)", made: .distantPast, folder: folder(one), need), ["saved", running, step, one, holds])
            case 9: (.notSaved(id(running), trouble, need), ["notSaved", running, trouble.rawValue, holds])
            case 10: (.restoring, ["restoring"])
            default: (.restored(need), ["restored", holds])
            }
            let result = Machine.handle(event.0, in: state) { id(100 + step) }
            state = result.0
            steps.append(event.1)
            let work = if case .saving(let job) = state.work { text(job) } else { "idle" }
            let effects = result.1.map { effect in
                switch effect {
                case .save(let job): "save \(text(job))"
                case .look(let copy, let place): "look \(text(copy)) \(number(place))"
                }
            }
            says.append("\(Self.text(state.folder.map(number))) \(state.last.map(text) ?? "-") \(state.trouble?.rawValue ?? "-") \(work) \(state.isRestoring) [\(effects.joined(separator: ", "))]")
        }
        return ["steps": steps, "says": says]
    }

    static func restore(_ random: inout Seeded) -> [String: Any] {
        typealias Machine = RestoreMachine
        func roll(_ sides: Int) -> Int { Int.random(in: 0..<sides, using: &random) }
        func source(_ number: Int) -> Machine.Source { .folder(URL(filePath: "/\(number)")) }
        func number(_ source: Machine.Source) -> Int { if case .folder(let url) = source { Int(url.lastPathComponent)! } else { -1 } }
        func name(_ number: Int) -> BackupName { BackupName(day: today, number: number) }
        func content(_ number: Int) -> Machine.Content { .init(backup: Backup(of: Records(), made: Date(timeIntervalSince1970: Double(number))), missingPhotos: 0) }
        func number(_ backup: Backup) -> Int { Int(backup.made.timeIntervalSince1970) }
        let troubles: [Machine.Trouble] = [.notABackup, .tooNew, .damaged, .noCopies]
        var state = Machine.State(), steps: [[Any]] = [], says: [String] = []
        for step in 1...14 {
            let one = roll(4)
            let running: Int = switch state.step {
            case .opening(let request) where roll(5) > 0, .replacing(let request) where roll(5) > 0: Self.number(request)
            default: 100 + roll(step + 1)
            }
            let event: (Machine.Event, [Any])
            switch step == 1 ? 0 : roll(12) {
            case 0, 1: event = (.picked(source(one)), ["picked", one])
            case 2: event = (.notPicked, ["notPicked"])
            case 3: event = (.pickedCopy(name(one)), ["pickedCopy", one])
            case 4...6:
                let copies = Array(0..<roll(4)), trouble = roll(3) == 0 ? troubles[roll(4)] : nil, copy = copies.first
                event = (.opened(id(running), .init(copies: copies.map(name), copy: copy.map(name), content: trouble.map { .failure($0) } ?? .success(content(one)))),
                         ["opened", running, copies, orNull(copy), orNull(trouble.map { "\($0)" }), one])
            case 7, 8: event = (.replace, ["replace"])
            case 9: event = (.replaced(id(running), missingPhotos: one), ["replaced", running, one])
            case 10: event = (.notReplaced(id(running)), ["notReplaced", running])
            default: event = (.back, ["back"])
            }
            let result = Machine.handle(event.0, in: state) { id(100 + step) }
            state = result.0
            steps.append(event.1)
            let page = switch state.step {
            case .choosing: "choosing"
            case .opening(let request): "opening \(Self.number(request))"
            case .found: "found"
            case .replacing(let request): "replacing \(Self.number(request))"
            case .done(let missing): "done \(missing)"
            }
            let effects = result.1.map { effect in
                switch effect {
                case .open(let from, let copy, let request): "open \(number(from)) \(Self.text(copy?.number)) \(Self.number(request))"
                case .replace(let from, let backup, let request): "replace \(number(from)) \(number(backup)) \(Self.number(request))"
                }
            }
            says.append("\(page) \(Self.text(state.source.map(number))) \(state.copies.map(\.number)) \(Self.text(state.copy?.number)) \(Self.text(state.content.map { number($0.backup) })) \(state.trouble.map { "\($0)" } ?? "-") [\(effects.joined(separator: ", "))]")
        }
        return ["steps": steps, "says": says]
    }
}
