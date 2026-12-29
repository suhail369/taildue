import Foundation
import Testing

/// The app has every text in English and Hindi. A missing one would show English in the middle of a Hindi screen.
@Suite struct TranslationTests {
    private struct Catalog: Decodable {
        struct Entry: Decodable { let extractionState: String?, localizations: [String: Language]? }
        struct Language: Decodable { let stringUnit: Unit? }
        struct Unit: Decodable { let state: String, value: String }
        let strings: [String: Entry]
    }

    private let texts: [(english: String, entry: Catalog.Entry, hindi: String?)]

    init() throws {
        var file = URL(filePath: #filePath)
        for _ in 0..<4 { file.deleteLastPathComponent() }
        // The second one holds what the phone says when it asks for a permission. There the English is a text of its own.
        texts = try ["App/Localizable.xcstrings", "App/InfoPlist.xcstrings"].flatMap { name in
            let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: file.appending(path: name)))
            return catalog.strings.filter { !$0.key.isEmpty }.map { ($0.value.localizations?["en"]?.stringUnit?.value ?? $0.key, $0.value, $0.value.localizations?["hi"]?.stringUnit?.value) }
        }
    }

    @Test func everyTextHasHindi() {
        #expect(texts.count > 600)
        for text in texts {
            #expect(text.hindi?.isEmpty == false, "no Hindi: \(text.english)")
            #expect(text.entry.extractionState != "stale", "no longer in the app: \(text.english)")
        }
    }

    /// A name, date or number that is missing or stands for another one would show nonsense, or crash.
    @Test func everythingFilledInIsThere() throws {
        for text in texts { #expect(try values(in: text.hindi ?? "") == values(in: text.english), "\(text.english) → \(text.hindi ?? "")") }
    }

    /// Hindi ends a sentence with "।".
    @Test func sentencesEndTheSameWay() {
        for text in texts {
            guard let hindi = text.hindi else { continue }
            let end = text.english.last == "." ? "।" : text.english.last.flatMap { "?…".contains($0) ? $0 : nil }
            if let end { #expect(hindi.last == end, "\(text.english) → \(hindi)") } else { #expect(!"।?….".contains(hindi.last ?? " "), "\(text.english) → \(hindi)") }
        }
    }

    /// Only names, units and what stands on a sticker stay in Latin letters, and what the phone itself is called by when it speaks English and the app does not.
    @Test func noEnglishIsLeft() {
        let allowed: Set = ["TailDue", "Apple", "iCloud", "Drive", "PDF", "Rabies", "kg", "lb", "zip", "Notifications"]
        for text in texts {
            let words = (text.hindi ?? "").replacing(/%(\d+\$)?(@|lld)/, with: " ").matches(of: /[A-Za-z]+/).map { String($0.output) }
            #expect(words.allSatisfy(allowed.contains), "\(text.hindi ?? "")")
        }
    }

    /// Kinds of the values, in the order in which the code hands them over.
    private func values(in text: String) throws -> [String] {
        let found = text.matches(of: /%(?:(\d+)\$)?(@|lld)/).map { (place: $0.output.1.flatMap { Int($0) }, kind: String($0.output.2)) }
        let numbered = found.compactMap { value in value.place.map { ($0, value.kind) } }
        if numbered.isEmpty { return found.map(\.kind) }
        try #require(numbered.count == found.count && Set(numbered.map(\.0)).count == found.count, "mixed or doubled: \(text)")
        return numbered.sorted { $0.0 < $1.0 }.map(\.1)
    }
}
