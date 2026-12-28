import SwiftUI

/// A state is always a word and an icon, never a colour alone.
public struct StatusTag: View {
    public enum Tone { case overdue, soon, plain }
    let text: Text
    let icon: String
    let tone: Tone

    public init(_ text: Text, icon: String, tone: Tone) {
        (self.text, self.icon, self.tone) = (text, icon, tone)
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
            Image(systemName: icon).imageScale(.small).accessibilityHidden(true)
            text
        }
        .font(.tag)
        .padding(.horizontal, 10)
        .padding(.vertical, Space.s1)
        .foregroundStyle(color)
        .background(fill, in: .rect(cornerRadius: 13))
    }

    private var color: Color { switch tone { case .overdue: .overdue; case .soon: .soon; case .plain: .textQuiet } }
    private var fill: Color { switch tone { case .overdue: .overdueSoft; case .soon: .soonSoft; case .plain: .panel } }
}

/// The pet's first letter on its colour. The name is always written next to it.
public struct PetBadge: View {
    let letter: String
    let color: Color
    let isLarge: Bool
    @ScaledMetric(relativeTo: .title2) private var small = 48.0
    @ScaledMetric(relativeTo: .largeTitle) private var large = 88.0

    public init(name: String, color: Color, isLarge: Bool = false) {
        (letter, self.color, self.isLarge) = (String(name.prefix(1)).uppercased(), color, isLarge)
    }

    public var body: some View {
        Text(verbatim: letter.isEmpty ? "?" : letter)
            .font(isLarge ? .screenTitle : .cardTitle)
            .foregroundStyle(Color.text)
            .frame(width: min(isLarge ? large : small, 110), height: min(isLarge ? large : small, 110))
            .background(color, in: .circle)
            .accessibilityHidden(true)
    }
}

extension View {
    /// The most urgent item gets the pet's colour. Every other card is quiet.
    public func card(_ fill: Color = .surface) -> some View {
        padding(Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: .rect(cornerRadius: Radius.lg))
            .overlay { if fill == .surface { RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Color.line) } }
    }

    /// The scrolling part of a screen, on the app's background and no wider than is easy to read.
    public func page() -> some View {
        frame(maxWidth: 600, alignment: .leading)
            .padding(.horizontal, Space.s5)
            .padding(.vertical, Space.s4)
            .frame(maxWidth: .infinity)
    }

    /// Buttons that stay in view at the bottom while the page scrolls.
    public func bottomBar<Bar: View>(@ViewBuilder _ bar: () -> Bar) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: Space.s2, content: bar)
                .frame(maxWidth: 600)
                .padding(.horizontal, Space.s5)
                .padding(.vertical, Space.s3)
                .frame(maxWidth: .infinity)
                .background(Color.ground)
        }
    }
}

/// How far along, as a bar and in words.
public struct StepBar: View {
    let step: Int
    let of: Int

    public init(step: Int, of: Int) { (self.step, self.of) = (step, of) }

    public var body: some View {
        ProgressView(value: Double(step), total: Double(of))
            .tint(.ink)
            .accessibilityLabel(Text("Step \(step) of \(of)"))
    }
}
