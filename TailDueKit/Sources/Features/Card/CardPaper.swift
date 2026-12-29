import DesignSystem
import Domain
import SwiftUI

/// The card on the screen. It says the same as the PDF, in the same words.
struct CardPaper: View {
    let card: VaccineCard
    let open: (VaccineCard.Line) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            head
            VStack(alignment: .leading, spacing: Space.s3) {
                allergies
                ForEach(card.lines) { line in
                    PaperLine()
                    CardLineView(line: line) { open(line) }
                }
                facts
                PaperLine()
                Text("Supports the paper booklet. Not an official certificate.").font(.footnote).foregroundStyle(Color.textQuiet)
            }
            .padding(Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(Color.text)
            // Paper stays light in dark mode, so what is written on it does too.
            .environment(\.colorScheme, .light)
            .background(Color.paper)
        }
        .clipShape(.rect(cornerRadius: Radius.lg))
        .overlay { RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Color.line) }
    }

    private var head: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ViewThatFits(in: .horizontal) {
                HStack { Text("Vaccination card"); Spacer(minLength: Space.s3); Text("Recorded by the owner") }
                VStack(alignment: .leading, spacing: 0) { Text("Vaccination card"); Text("Recorded by the owner") }
            }
            .font(.tag)
            Labelled(badge: PetFace(kind: card.pet.kind, photo: card.pet.photo, color: .ready(.surface), size: .large)) {
                Text(verbatim: card.pet.name).font(.question).accessibilityAddTraits(.isHeader)
                card.pet.identity.font(.detail)
                if let birth = card.pet.birth { Text("Born \(birth.words)").font(.detail) }
                card.ageText?.font(.detail)
            }
        }
        .foregroundStyle(card.color.text)
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(card.color.fill)
    }

    @ViewBuilder private var allergies: some View {
        // Not "no allergies": the app only knows what was recorded.
        if card.allergies.isEmpty { Text("No allergies recorded").font(.rowTitle) }
        ForEach(card.allergies) { allergy in
            HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Color.overdue).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Allergic to \(allergy.what)").font(.rowTitle)
                    if !allergy.happened.isEmpty { Text(verbatim: allergy.happened).font(.detail) }
                    allergy.level?.name.font(.tag).foregroundStyle(allergy.level == .serious ? Color.overdue : .textQuiet)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder private var facts: some View {
        if !card.pet.chip.isEmpty {
            PaperLine()
            fact("Microchip") { Text(verbatim: card.pet.chip).monospacedDigit().textSelection(.enabled) }
        }
        if let vet = card.vet {
            PaperLine()
            fact("Usual vet") {
                Text(verbatim: vet.name)
                if let place = vet.place { Text(verbatim: place) }
            }
        }
    }

    private func fact(_ title: LocalizedStringKey, @ViewBuilder _ value: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.footnote).foregroundStyle(Color.textQuiet)
            value()
        }
        .accessibilityElement(children: .combine)
    }
}

/// Stronger than between rows, because in dark mode the paper is not quite white.
private struct PaperLine: View {
    var body: some View { Rectangle().fill(Color.lineStrong.opacity(0.4)).frame(height: 1).accessibilityHidden(true) }
}

private struct CardLineView: View {
    let line: VaccineCard.Line
    let open: () -> Void
    @ScaledMetric(relativeTo: .headline) private var width = 56.0
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s2)) : AnyLayout(HStackLayout(alignment: .top, spacing: Space.s3))
        let width = min(width, 110)
        layout {
            if let photo = line.photo {
                Button(action: open) { SmallPage(id: photo).frame(width: width, height: width * 1.3) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Photo of the sticker for \(line.item.title)"))
                    .accessibilityHint(Text("Shows it large"))
            } else if !textSize.isAccessibilitySize {
                // Keeps the names below each other. With very large text there is no column to keep.
                Text("No photo").font(.caption).foregroundStyle(Color.textQuiet).multilineTextAlignment(.center)
                    .padding(Space.s1)
                    .frame(width: width, height: width * 1.3)
                    .overlay { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Color.lineStrong, style: .init(lineWidth: 1.5, dash: [5, 4])) }
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: line.item.title).font(.rowTitle)
                line.dose?.smallPrint.productText?.font(.detail)
                line.givenText.font(.detail)
                line.nextText?.font(.detail)
                line.dose?.smallPrint.batchWords?.font(.detail)
                if let vet = line.dose?.vet { Text("Given by \(vet)").font(.detail).foregroundStyle(Color.textQuiet) }
            }
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }
}
