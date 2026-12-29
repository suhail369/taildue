import DesignSystem
import Domain
import SwiftUI

// The parts of a PDF page. Every one is as wide as the page and brings the space above it. Each has a limit of lines,
// so that a very long text ends with "…" on the page and never runs off it.

struct CardPageHead: View {
    let card: VaccineCard
    let face: PetPicture

    var body: some View {
        let color = card.color
        HStack(spacing: 14) {
            PetBadge(face, color: .ready(.surface), size: .regular)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: card.pet.name).font(.system(size: 22, weight: .bold, design: .rounded)).lineLimit(3)
                card.pet.identity.lineLimit(2)
                if let birth = card.pet.birth { Text("Born \(birth.words)") }
                card.ageText?.lineLimit(2)
                if !card.pet.chip.isEmpty { Text("Microchip \(card.pet.chip)").lineLimit(2) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 1) {
                Text("Vaccination card").fontWeight(.semibold)
                Text("Recorded by the owner")
                Text(verbatim: card.made.long)
            }
            .layoutPriority(1)
        }
        .foregroundStyle(color.text)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(color.fill, in: .rect(cornerRadius: 10))
        .padding(.bottom, 8)
    }
}

/// On top of every page but the first.
struct CardPageTitle: View {
    let card: VaccineCard
    let page: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: card.pet.name).font(.system(size: 18, weight: .bold, design: .rounded)).lineLimit(1)
            Text("Vaccination card, page \(page)")
        }
        .padding(.bottom, 8)
    }
}

struct CardPageAllergy: View {
    /// Nil when none was recorded, which is not the same as having none.
    let allergy: Allergy?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let allergy {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Color.overdue)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("Allergic to \(allergy.what)").fontWeight(.semibold).lineLimit(4)
                        allergy.level?.name.fontWeight(.semibold).foregroundStyle(allergy.level == .serious ? Color.overdue : .textQuiet).layoutPriority(1)
                    }
                    if !allergy.happened.isEmpty { Text(verbatim: allergy.happened).lineLimit(8) }
                }
            } else {
                Text("No allergies recorded").fontWeight(.semibold)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: The table

private struct CardColumns<Item: View, Given: View, Next: View, Batch: View, Vet: View>: View {
    let hasNext: Bool
    let hasBatches: Bool
    @ViewBuilder let item: Item
    @ViewBuilder let given: Given
    @ViewBuilder let next: Next
    @ViewBuilder let batch: Batch
    @ViewBuilder let vet: Vet

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            item.frame(maxWidth: .infinity, alignment: .leading)
            place(given, 76)
            if hasNext { place(next, hasBatches ? 84 : 120) }
            if hasBatches { place(batch, 84) }
            place(vet, hasBatches ? 88 : 100)
        }
        .monospacedDigit()
        .padding(.vertical, 5)
    }

    /// Keeps its width without anything in it. A frame around nothing is left out, and what comes after it would stand below the wrong word.
    private func place(_ content: some View, _ width: Double) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear.frame(height: 0)
            content
        }
        .frame(width: width, alignment: .leading)
    }
}

struct CardTableHead: View {
    let hasNext: Bool
    let hasBatches: Bool

    var body: some View {
        CardColumns(hasNext: hasNext, hasBatches: hasBatches) { Text("Item") } given: { Text("Given") } next: { Text("Next due") } batch: { Text("Batch") } vet: { Text("Vet") }
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(Color.textQuiet)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.text).frame(height: 1.5) }
            .padding(.top, 8)
    }
}

struct CardTableLine: View {
    let line: VaccineCard.Line
    let hasBatches: Bool

    var body: some View {
        CardColumns(hasNext: line.next != nil, hasBatches: hasBatches) {
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: line.item.title).fontWeight(.semibold).lineLimit(5)
                line.dose?.smallPrint.productText?.lineLimit(3)
            }
        } given: {
            // Of a licence the app knows only when it was typed in, which nobody asks for.
            if line.item.isLicence { EmptyView() } else if let dose = line.dose { Text(verbatim: dose.given.short) } else { Text("Not given yet") }
        } next: {
            switch line.next {
            case _ where line.item.isLicence: line.nextText
            case .due(let day): Text(verbatim: day.short)
            case .wasDue(let day): Text("Was due \(day.short)")
            case .notEntered: Text("No next date entered")
            case nil: EmptyView()
            }
        } batch: {
            line.dose?.smallPrint.batchText?.lineLimit(5)
        } vet: {
            Text(verbatim: line.dose?.vet ?? "").lineLimit(4)
        }
        .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 1) }
    }
}

struct CardPageVet: View {
    let vet: VaccineCard.UsualVet

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("Usual vet").fontWeight(.semibold)
            Text(verbatim: [vet.name, vet.place, vet.phone].compactMap(\.self).joined(separator: ", ")).lineLimit(4)
        }
        .padding(.top, 14)
    }
}

// MARK: Photos

struct CardPhotoRow: View {
    let row: [VaccineCard.Photo]
    let photos: [UUID: CGImage]

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ForEach(row) { photo in
                VStack(alignment: .leading, spacing: 5) {
                    // The whole photo, because a batch number can stand at its edge.
                    Color.panel.frame(height: 150).overlay {
                        if let picture = photos[photo.id] { Image(decorative: picture, scale: 1).resizable().scaledToFit() }
                        else { Text("The photo is missing").font(.system(size: 10)).foregroundStyle(Color.textQuiet).multilineTextAlignment(.center).padding(8) }
                    }
                    .clipShape(.rect(cornerRadius: 6))
                    VStack(alignment: .leading, spacing: 1) {
                        // A page with more stickers than this has them all in the table.
                        ForEach(photo.lines.prefix(6)) { line in
                            Text(verbatim: line.item.title).fontWeight(.semibold).lineLimit(2)
                            line.photoText
                        }
                    }
                }
                .frame(width: (CardPDF.Paper.width - 14 * 3) / 4, alignment: .topLeading)
            }
        }
        .padding(.top, 16)
    }
}

struct CardPageFoot: View {
    let card: VaccineCard
    let page: Int
    let of: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("Recorded by the owner. This card supports the paper booklet and is not an official certificate.")
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("Made with TailDue on \(card.made.long). It does not update after that day.").frame(maxWidth: .infinity, alignment: .leading)
                if of > 1 { Text("Page \(page) of \(of)").layoutPriority(1) }
            }
        }
        .font(.system(size: 10))
        .foregroundStyle(Color.textQuiet)
        .padding(.top, 8)
        .overlay(alignment: .top) { Rectangle().fill(Color.line).frame(height: 1) }
    }
}
