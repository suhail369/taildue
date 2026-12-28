import Foundation
import Services
import Testing

struct TemporaryFilesTests {
    /// An older card, perhaps with a phone number, must not stay on the phone.
    @Test func onlyTheNewestFileIsThere() async throws {
        let home = FileManager.default.temporaryDirectory.appending(path: "taildue-\(UUID())")
        defer { try? FileManager.default.removeItem(at: home) }
        let files = TemporaryFiles(temporary: home)
        await files.removeAll()
        let first = try await files.write(Data("one".utf8), named: "महाराजा vaccination card 2026-12-28.pdf")
        #expect(try Data(contentsOf: first) == Data("one".utf8))
        let second = try await files.write(Data("two".utf8), named: "Bruno.pdf")
        #expect(second.lastPathComponent == "Bruno.pdf" && !FileManager.default.fileExists(atPath: first.path))
        await files.removeAll()
        #expect(!FileManager.default.fileExists(atPath: second.path))
    }
}
