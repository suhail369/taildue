import DesignSystem
import Domain
@testable import Features
import Foundation
import ImageIO
import PDFKit
import SwiftUI
import Testing
import UniformTypeIdentifiers

/// Opens the PDF the way its reader does, and looks at what is written in it.
struct CardPDFTests {
    let today = Day(2026, 12, 28)

    /// Noise, which no format can make small, so the worst photo there is.
    static let noise: CGImage = {
        let width = 1200, height = 1600
        var random = SystemRandomNumberGenerator()
        let dots = Data((0..<width * height / 2).flatMap { _ in withUnsafeBytes(of: random.next()) { Array($0) } })
        let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: .init(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                            provider: CGDataProvider(data: dots as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
        let file = NSMutableData(), end = CGImageDestinationCreateWithData(file, UTType.jpeg.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(end, image, [kCGImageDestinationLossyCompressionQuality: 0.7] as CFDictionary)
        CGImageDestinationFinalize(end)
        return CGImage(jpegDataProviderSource: CGDataProvider(data: file)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    }()

    func pdf(name: String = "Bruno", items: [String], photos: Int = 0, allergies: [(String, String)] = [], archived: Day? = nil, phone: Bool = false, licence: Bool? = nil, prints: [SmallPrint] = []) throws -> PDFDocument {
        let vet = Vet(id: UUID(), name: "Dr Mehta", clinic: "City Pet Clinic", phones: [.init("+91 98765 43210")])
        let pet = Pet(id: UUID(), name: name, kind: .dog, tint: .sky, archived: archived, added: .distantPast, vets: [vet.id], usualVet: vet.id, breed: "Labrador", sex: .male, birth: .month(6, year: 2022), chip: "985 112 003 456 789")
        let pages = (0..<photos).map { BookletPhoto(id: UUID(), petID: pet.id, added: Date(timeIntervalSince1970: Double($0))) }
        let tracked = items.map { TrackedItem(id: UUID(), petID: pet.id, kind: .vaccine, name: $0) } + (licence == nil ? [] : [TrackedItem(id: UUID(), petID: pet.id, kind: .licence, name: "")])
        let doses = tracked.enumerated().map { Dose(id: UUID(), itemID: $1.id, given: Day(2026, 3, 14), nextDue: $1.isLicence ? Day(2027, 3, 31) : Day(2027, 3, 14), recorded: .distantPast, photo: $0 < photos ? pages[$0].id : nil, vet: "Dr Lakshmi", smallPrint: $0 < prints.count ? prints[$0] : SmallPrint()) }
        let records = Records(pets: [pet], items: tracked, doses: doses, booklet: pages, allergies: allergies.map { Allergy(id: UUID(), petID: pet.id, what: $0.0, happened: $0.1, level: .serious, added: .distantPast) }, vets: [vet])
        var extras = VaccineCard.Extras()
        extras.vetPhone = phone
        extras.licence = licence ?? false
        let card = try #require(VaccineCard(of: pet, in: records, on: today, with: extras))
        // The last photo has no file.
        let data = try #require(CardPDF(card: card, face: .paw, photos: Dictionary(uniqueKeysWithValues: pages.dropLast().map { ($0.id, CardPDFTests.noise) })).data(title: card.fileName))
        if let folder = ProcessInfo.processInfo.environment["CARD_PDFS"] { try data.write(to: URL(filePath: folder).appending(path: "\(name.prefix(12)) \(items.count) \(photos).pdf")) }
        #expect(data.count < 200_000 + photos * 1_600_000, "photos stay as small as they were")
        return try #require(PDFDocument(data: data))
    }

    func text(_ pdf: PDFDocument) -> String { (pdf.string ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ") }

    @Test func everyFactIsRealTextOnOnePage() throws {
        let pdf = try pdf(items: ["Rabies", "DHPPi and Lepto", "Kennel cough"], photos: 3, allergies: [("penicillin", "Swollen face, June 2025")])
        #expect(pdf.pageCount == 1 && pdf.page(at: 0)?.bounds(for: .mediaBox).size == CGSize(width: 595, height: 842))
        let text = text(pdf)
        for fact in ["Bruno", "Dog, Labrador, male", "Born June 2022", "Age on \(today.long): about 4 years and 6 months", "Microchip 985 112 003 456 789", "Vaccination card", "Recorded by the owner", "Allergic to penicillin", "Serious", "Swollen face, June 2025", "Rabies", "DHPPi and Lepto", "Kennel cough",
                     Day(2026, 3, 14).short, Day(2027, 3, 14).short, "Dr Lakshmi", "Usual vet Dr Mehta, City Pet Clinic", "not an official certificate", today.long, "The photo is missing"] {
            #expect(text.contains(fact), "\(fact)")
        }
        #expect(!text.contains("Page 1") && !text.contains("98765"))
        #expect(pdf.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String == "Bruno vaccination card 2026-12-28")
    }

    /// The app does not know whether an archived pet still gets older.
    @Test func anArchivedPetHasABirthdayAndNoAge() throws {
        let text = text(try pdf(items: ["Rabies"], archived: today))
        #expect(text.contains("Born June 2022") && !text.contains("Age on"))
    }

    @Test func theVetsNumberIsOnlyInItWhenTheOwnerAsks() throws {
        #expect(!text(try pdf(items: ["Rabies"])).contains("43210"))
        #expect(text(try pdf(items: ["Rabies"], phone: true)).contains("+91 98765 43210"))
    }

    /// Its photo may show where the owner lives.
    @Test func aCityLicenceIsOnlyInItWhenTheOwnerAsks() throws {
        let without = text(try pdf(items: ["Rabies"], photos: 1, licence: false)), with = text(try pdf(items: ["Rabies"], licence: true))
        #expect(without.contains("Rabies") && !without.contains("licence") && !without.contains(Day(2027, 3, 31).short))
        #expect(with.contains("City licence") && with.contains("Runs out") && with.contains(Day(2027, 3, 31).short))
    }

    @Test func batchNumbersHaveAColumnOnlyWhenThereAreSome() throws {
        let without = text(try pdf(items: ["Rabies"], prints: [SmallPrint(product: "Rabivax")]))
        #expect(without.contains("Rabivax") && !without.contains("Batch"))
        // Longer than its column, and nothing of it may be lost.
        let long = "PCGN20260000ABCDEF12345XYZ", with = text(try pdf(items: ["Rabies", "DHPPi and Lepto", "Kennel cough"], prints: [SmallPrint(product: "Rabivax", batch: "A214B03"), SmallPrint(batch: long)]))
        #expect(with.contains("Batch") && with.contains("A214B03") && with.contains("Rabivax") && with.contains("Dr Lakshmi") && with.contains(Day(2027, 3, 14).short))
        #expect(with.replacingOccurrences(of: " ", with: "").contains(long))
    }

    /// A line without a batch, a next date or a day must leave that place empty. Otherwise a date stands below the wrong word.
    @Test func everythingStandsBelowItsOwnWord() throws {
        let pdf = try pdf(items: ["Rabies", "DHPPi and Lepto", "Kennel cough"], licence: true, prints: [SmallPrint(batch: "A214B03")]), page = try #require(pdf.page(at: 0))
        func left(_ words: String) -> [Double] { pdf.findString(words, withOptions: []).map { ($0.bounds(for: page).minX * 2).rounded() / 2 } }
        func stands(_ words: String, below head: String, times: Int) -> Bool { left(words).count == times && left(words).allSatisfy { abs($0 - left(head)[0]) < 3 } }
        #expect(stands(Day(2026, 3, 14).short, below: "Given", times: 3))
        #expect(stands(Day(2027, 3, 14).short, below: "Next due", times: 3))
        #expect(stands("Runs out", below: "Next due", times: 1))
        #expect(stands("A214B03", below: "Batch", times: 1))
        #expect(stands("Dr Lakshmi", below: "Vet", times: 4))
    }

    /// Forty items and long words: nothing may be lost where a page ends.
    @Test func manyItemsGoOnOnTheNextPage() throws {
        let items = (10..<50).map { "Item \($0) " + String(repeating: "as printed on the sticker ", count: $0 % 4) }
        let long = String(repeating: "Swollen face and itching. ", count: 60)
        let pdf = try pdf(name: "Maharaja Sheru Singh of Indiranagar and all the lanes behind it", items: items, photos: 9, allergies: [("penicillin", long), ("chicken", long), ("beef", "")])
        let text = text(pdf)
        #expect(pdf.pageCount > 2)
        for number in 10..<50 { #expect(text.contains("Item \(number)")) }
        for page in 0..<pdf.pageCount {
            let page = try #require(pdf.page(at: page)?.string)
            #expect(page.contains("Maharaja") && page.contains("not an official certificate"))
        }
        #expect(text.contains("Page 1 of \(pdf.pageCount)") && text.contains("The photos are on page"))
    }

    @Test func anArchivedPetHasNothingComingUp() throws {
        let text = text(try pdf(items: ["Rabies"], archived: Day(2026, 12, 20)))
        #expect(text.contains("Rabies") && !text.contains("Next due") && !text.contains(Day(2027, 3, 14).short))
    }

    @Test func aNameInHindiIsDrawn() throws {
        let pdf = try pdf(name: "महाराजा शेरू सिंह", items: ["Rabies"])
        #expect(text(pdf).contains("महाराजा") && pdf.pageCount == 1)
    }
}
