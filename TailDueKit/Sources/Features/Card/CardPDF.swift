import CoreGraphics
import DesignSystem
import Domain
import SwiftUI

/// The vaccination card on A4 pages. The text is real text, so it can be searched, copied and read aloud.
struct CardPDF {
    let card: VaccineCard
    let face: PetPicture
    /// The photos of the stickers. One that is missing is shown as missing.
    let photos: [UUID: CGImage]

    enum Paper {
        static let size = CGSize(width: 595, height: 842)
        static let side = 40.0, top = 36.0, foot = 78.0
        static let width = size.width - 2 * side
        static let photosBeside = 4
    }

    private var rows: [[VaccineCard.Photo]] {
        stride(from: 0, to: card.photos.count, by: Paper.photosBeside).map { Array(card.photos[$0..<min($0 + Paper.photosBeside, card.photos.count)]) }
    }

    func data(title: String) -> Data? {
        let result = NSMutableData()
        var box = CGRect(origin: .zero, size: Paper.size)
        guard let consumer = CGDataConsumer(data: result), let pdf = CGContext(consumer: consumer, mediaBox: &box, [kCGPDFContextTitle: title, kCGPDFContextCreator: "TailDue"] as CFDictionary) else { return nil }
        let rows = rows, pages = layout(rows).pages
        for (index, page) in pages.enumerated() {
            pdf.beginPDFPage(nil)
            for spot in page { draw(view(spot.block, page: index + 1, rows: rows), at: Paper.top + spot.top, in: pdf) }
            draw(CardPageFoot(card: card, page: index + 1, of: pages.count), at: Paper.size.height - Paper.foot + 12, in: pdf)
            pdf.endPDFPage()
        }
        pdf.closePDF()
        return result.length > 0 ? result as Data : nil
    }

    private func layout(_ rows: [[VaccineCard.Photo]]) -> CardLayout {
        func height(_ block: CardLayout.Block) -> Double {
            var height = 0.0
            renderer(view(block, page: 2, rows: rows)).render { size, _ in height = size.height }
            return height
        }
        let heights = CardLayout.Heights(head: height(.head), title: height(.title), allergies: (0..<max(1, card.allergies.count)).map { height(.allergy($0)) }, tableHead: height(.tableHead),
                                         lines: card.lines.indices.map { height(.line($0)) }, vet: card.vet == nil ? nil : height(.vet), photosOn: height(.photosOn(page: 2)), photoRows: rows.indices.map { height(.photoRow($0)) })
        return CardLayout(heights, room: Paper.size.height - Paper.top - Paper.foot)
    }

    @ViewBuilder private func view(_ block: CardLayout.Block, page: Int, rows: [[VaccineCard.Photo]]) -> some View {
        switch block {
        case .head: CardPageHead(card: card, face: face)
        case .title: CardPageTitle(card: card, page: page)
        case .allergy(let index): CardPageAllergy(allergy: card.allergies.isEmpty ? nil : card.allergies[index])
        case .tableHead: CardTableHead(hasNext: card.hasNext, hasBatches: card.hasBatches)
        case .line(let index): CardTableLine(line: card.lines[index], hasBatches: card.hasBatches)
        case .vet: if let vet = card.vet { CardPageVet(vet: vet) }
        case .photosOn(let page): Text("The photos are on page \(page).").padding(.top, 14)
        case .photoRow(let index): CardPhotoRow(row: rows[index], photos: photos)
        }
    }

    /// A PDF counts from the bottom of the page.
    private func draw(_ view: some View, at top: Double, in pdf: CGContext) {
        renderer(view).render(rasterizationScale: 3) { size, draw in
            pdf.saveGState()
            pdf.translateBy(x: Paper.side, y: Paper.size.height - top - size.height)
            draw(pdf)
            pdf.restoreGState()
        }
    }

    /// Paper is white and has one text size, whatever the phone is set to.
    private func renderer(_ view: some View) -> ImageRenderer<some View> {
        ImageRenderer(content: view
            .font(.system(size: 11))
            .foregroundStyle(Color.text)
            .multilineTextAlignment(.leading)
            .frame(width: Paper.width, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .environment(\.colorScheme, .light)
            .environment(\.locale, Speech.now.locale)
            .dynamicTypeSize(.large))
    }
}

extension VaccineCard {
    /// An archived pet has no column for what comes next.
    var hasNext: Bool { lines.contains { $0.next != nil } }
}
