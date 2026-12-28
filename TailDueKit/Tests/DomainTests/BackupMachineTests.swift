import Domain
import Foundation
import Testing

struct BackupMachineTests {
    /// Whatever happens, and in whatever order, nothing is lost and the last copy is what the phone holds.
    @Test func thousandsOfRandomLives() {
        for seed in 0..<3_000 {
            var world = BackupWorld(seed: seed)
            for _ in 0..<60 {
                world.live()
                let broken = world.check()
                #expect(broken.isEmpty, "seed \(seed): \(broken)")
                guard broken.isEmpty else { return }
            }
            let broken = world.settle()
            #expect(broken.isEmpty, "seed \(seed), at the end: \(broken)")
            guard broken.isEmpty else { return }
        }
    }

    // MARK: Copies

    let safe = BackupMachine.Folder(bookmark: Data("safe".utf8), name: "Safe"), today = Day(2026, 12, 28)

    func need(_ names: String...) -> BackupMachine.Need {
        .init(day: today, records: Records(pets: names.map { Pet(id: UUID(), name: $0, kind: .dog, tint: .sky, added: .distantPast) }, items: [], doses: []))
    }

    @Test func anEmptyAppAndAnUnchangedOneSaveNothing() throws {
        var state = BackupMachine.State()
        func send(_ event: BackupMachine.Event) -> BackupMachine.Job? {
            let (next, effects) = BackupMachine.handle(event, in: state, newID: { UUID() })
            state = next
            return effects.lazy.compactMap { if case .save(let job) = $0 { job } else { nil } }.first
        }
        #expect(send(.chosen(safe, need())) == nil)
        let bruno = need("Bruno")
        let job = try #require(send(.asked(bruno)))
        #expect(state.isSaving && job.replacing == nil)
        #expect(send(.asked(bruno)) == nil, "only one at a time")
        #expect(send(.saved(UUID(), file: "x", made: .now, folder: safe, bruno)) == nil && state.isSaving, "an answer to something else")
        #expect(send(.saved(job.id, file: "2026-12-28 TailDue.json", made: .now, folder: safe, bruno)) == nil && !state.isSaving)
        #expect(send(.asked(bruno)) == nil, "nothing changed")
        #expect(try #require(send(.asked(need("Bruno", "Loki")))).replacing == "2026-12-28 TailDue.json")
    }

    @Test func aFailureIsShownAndTriedAgainLater() throws {
        var (state, effects) = BackupMachine.handle(.chosen(safe, need("Bruno")), in: .init(), newID: { UUID() })
        guard case .save(let job) = effects.first else { throw CancellationError() }
        (state, effects) = BackupMachine.handle(.notSaved(job.id, .folderGone, need("Bruno")), in: state, newID: { UUID() })
        #expect(state.trouble == .folderGone && effects.isEmpty && state.last == nil)
        (state, effects) = BackupMachine.handle(.asked(need("Bruno")), in: state, newID: { UUID() })
        #expect(effects.count == 1)
    }

    /// Vaccinations can be a year apart, so an owner would trust a deleted copy for a long time.
    @Test func aCopyThatIsGoneIsSavedAgainWithoutAnyChange() throws {
        let bruno = need("Bruno")
        var (state, effects) = BackupMachine.handle(.chosen(safe, bruno), in: .init(), newID: { UUID() })
        guard case .save(let job) = effects.first else { throw CancellationError() }
        (state, effects) = BackupMachine.handle(.saved(job.id, file: "2026-12-28 TailDue.json", made: .now, folder: safe, bruno), in: state, newID: { UUID() })
        #expect(effects.isEmpty, "it was just written")
        (state, effects) = BackupMachine.handle(.asked(bruno), in: state, newID: { UUID() })
        let last = try #require(state.last)
        #expect(effects == [.look(for: last, in: safe)] && !state.isSaving)
        let (saving, saves) = BackupMachine.handle(.gone(last, bruno), in: state, newID: { UUID() })
        #expect(saving.isSaving && saves.count == 1)
        // Late, about a copy in a folder that is not used any more.
        let (off, _) = BackupMachine.handle(.turnedOff, in: state, newID: { UUID() })
        #expect(BackupMachine.handle(.gone(last, bruno), in: off, newID: { UUID() }) == (off, []))
    }

    // MARK: Restoring

    @Test func aDamagedCopyLeavesTheOtherDaysToChooseFrom() {
        let days = [BackupName(day: today), BackupName(day: today.adding(days: -1))], request = UUID()
        var (state, effects) = RestoreMachine.handle(.picked(.folder(URL(filePath: "/A"))), in: .init(), newID: { request })
        #expect(effects.count == 1)
        (state, _) = RestoreMachine.handle(.opened(request, .init(copies: days, copy: days[0], content: .failure(.damaged))), in: state, newID: { request })
        #expect(state.step == .found && state.trouble == .damaged && state.content == nil)
        #expect(RestoreMachine.handle(.replace, in: state, newID: { request }).1.isEmpty, "nothing to restore")
        (state, effects) = RestoreMachine.handle(.pickedCopy(days[1]), in: state, newID: { request })
        #expect(effects == [.open(.folder(URL(filePath: "/A")), days[1], request: request)])
    }

    @Test func aFileThatCannotBeReadGoesBackToChoosing() {
        let request = UUID()
        var (state, _) = RestoreMachine.handle(.picked(.file(URL(filePath: "/a.zip"))), in: .init(), newID: { request })
        #expect(RestoreMachine.handle(.opened(UUID(), .init(content: .failure(.tooNew))), in: state, newID: { UUID() }).0 == state, "a late answer")
        (state, _) = RestoreMachine.handle(.opened(request, .init(content: .failure(.tooNew))), in: state, newID: { UUID() })
        #expect(state.step == .choosing && state.trouble == .tooNew)
    }
}
