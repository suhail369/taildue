import Domain
@testable import Features
import Foundation
import Testing

@Suite(.serialized) struct SpeechTests {
    @Test(arguments: ["en_IN", "en_US", "en_GB", "fr_FR"]) func theRegionStays(phone: String) {
        let phone = Locale(identifier: phone), hindi = Speech.locale(for: .hindi, on: phone)
        #expect(hindi.language.languageCode == .hindi && hindi.language.script == .devanagari)
        #expect(hindi.region == phone.region && hindi.measurementSystem == phone.measurementSystem && hindi.hourCycle == phone.hourCycle)
        #expect(Speech.locale(for: .english, on: hindi).language.languageCode == .english)
    }

    @Test func aPhoneThatSpeaksItAlreadyIsLeftAlone() {
        #expect(Speech.locale(for: .english, on: Locale(identifier: "en_IN@hours=h23")) == Locale(identifier: "en_IN@hours=h23"))
    }

    @Test func datesHoursAndListsFollow() {
        defer { Speech.now.use(.english) }
        Speech.now.use(.hindi)
        #expect(Day(2027, 12, 28).long.contains("दिसंबर") && ["Bruno", "Kaju"].spoken.contains("और"))
        Speech.now.use(.english)
        #expect(Day(2027, 12, 28).long.contains("December") && ["Bruno", "Kaju"].spoken.contains("and"))
    }

    /// `String(localized:)` stays in the language the app was started in, so one of them would mix two languages on a screen.
    @Test func everyTextAsksForTheLanguage() throws {
        var folder = URL(filePath: #filePath)
        for _ in 0..<3 { folder.deleteLastPathComponent() }
        let files = try #require(FileManager.default.enumerator(at: folder.appending(path: "Sources"), includingPropertiesForKeys: nil)).compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        #expect(files.count > 80)
        for file in files where file.lastPathComponent != "Speech.swift" {
            let code = try String(contentsOf: file, encoding: .utf8)
            for old in ["String(localized:", ".formatted(.list", ".formatted(date:", ".navigationTitle("] { #expect(!code.contains(old), "\(old) in \(file.lastPathComponent)") }
        }
    }
}
