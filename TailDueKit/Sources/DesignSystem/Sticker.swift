import SwiftUI

/// A dose looks like the label a vet pastes into the booklet. Recording it stamps it.
public struct DoseSticker: View {
    let title: Text
    let corner: Text
    let color: Color
    /// Empty for an archived pet, which has nothing coming up.
    let nextDue: Text?
    let stamp: Text
    let lands: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isStamped = false

    public init(title: Text, corner: Text, color: Color, nextDue: Text?, stamp: Text, lands: Bool = false) {
        (self.title, self.corner, self.color, self.nextDue, self.stamp, self.lands) = (title, corner, color, nextDue, stamp, lands)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack { title.font(.rowTitle); Spacer(); corner.font(.tag) }.lineLimit(1)
                VStack(alignment: .leading) { title.font(.rowTitle); corner.font(.tag) }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(Color.text)
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .background(color)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top) { fact; Spacer(minLength: Space.s3); mark }
                VStack(alignment: .leading, spacing: Space.s4) { fact; mark }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Space.s4)
        }
        .background(Color.paper)
        .clipShape(.rect(cornerRadius: Radius.sm))
        .shadow(color: .black.opacity(0.14), radius: 8, y: 3)
        .accessibilityElement(children: .combine)
        .sensoryFeedback(.impact(weight: .heavy), trigger: isStamped) { _, now in now && lands }
        .task {
            guard !isStamped else { return }
            withAnimation(!lands ? nil : reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.36, bounce: 0.3)) { isStamped = true }
        }
    }

    @ViewBuilder private var fact: some View {
        if let nextDue {
            VStack(alignment: .leading, spacing: 2) {
                Text("Next due").font(.footnote).foregroundStyle(Color.onPaperQuiet)
                nextDue.font(.figure).foregroundStyle(Color.onPaper)
            }
        }
    }

    private var mark: some View {
        VStack(spacing: 0) {
            Text("Given").font(.cardTitle)
            stamp.font(.tag)
        }
        .foregroundStyle(Color.stamp)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .overlay { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Color.stamp, lineWidth: 2) }
        .padding(3)
        .overlay { RoundedRectangle(cornerRadius: 13).strokeBorder(Color.stamp, lineWidth: 1) }
        .rotationEffect(.degrees(-7))
        .scaleEffect(isStamped || reduceMotion ? 1 : 1.6)
        .opacity(isStamped ? 1 : 0)
    }
}
