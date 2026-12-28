import CoreGraphics
import DesignSystem
import SwiftUI

/// The pages of the PDF, small and next to each other. A tap shows one large.
struct CardPages: View {
    let pdf: Data?
    /// A new one is being made, so this one is no longer what will be sent.
    let isOld: Bool
    let open: (LargePicture) -> Void
    @State private var pages: [CGImage] = []

    var body: some View {
        Group {
            // One page stands in the middle. More of them start at the first.
            if pages.count > 1 { ScrollView(.horizontal) { row }.scrollIndicators(.hidden).scrollClipDisabled() } else { row.frame(maxWidth: .infinity) }
        }
        .opacity(isOld ? 0.5 : 1)
        .task(id: pdf) { if let pdf { pages = await PDFPages.pictures(of: pdf, scale: 1.5) } }
    }

    private var row: some View {
        HStack(spacing: Space.s3) {
            if pages.isEmpty { Color.panel.frame(width: 212, height: 300).overlay { ProgressView() } }
            ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                Button { show(index) } label: {
                    Image(decorative: page, scale: 1).resizable().frame(width: 212, height: 300)
                        .clipShape(.rect(cornerRadius: 4))
                        .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(Color.lineStrong) }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Page \(index + 1) of \(pages.count)"))
                .accessibilityHint(Text("Shows it large"))
            }
        }
    }

    private func show(_ index: Int) {
        guard let pdf else { return }
        open(LargePicture(title: Text("Page \(index + 1) of \(pages.count)"), detail: nil) { await PDFPages.pictures(of: pdf, scale: 4, only: index).first })
    }
}

nonisolated enum PDFPages {
    /// Drawn from the finished file itself, so nothing can look different from what is sent.
    @concurrent static func pictures(of pdf: Data, scale: Double, only: Int? = nil) async -> [CGImage] {
        guard let source = CGDataProvider(data: pdf as CFData), let file = CGPDFDocument(source) else { return [] }
        return (0..<file.numberOfPages).filter { only == nil || $0 == only }.compactMap { index in
            guard let page = file.page(at: index + 1) else { return nil }
            let box = page.getBoxRect(.mediaBox), size = CGSize(width: box.width * scale, height: box.height * scale)
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let paper = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
            paper.setFillColor(CGColor(gray: 1, alpha: 1))
            paper.fill(CGRect(origin: .zero, size: size))
            paper.scaleBy(x: scale, y: scale)
            paper.interpolationQuality = .high
            paper.drawPDFPage(page)
            return paper.makeImage()
        }
    }
}
