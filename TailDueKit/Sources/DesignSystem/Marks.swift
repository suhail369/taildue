import SwiftUI

/// A state is always a word and an icon, never a colour alone.
public struct StatusTag: View {
    public enum Tone { case overdue, soon, booked, plain }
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
        // With very large text a tag takes more lines, it is never cut off.
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 10)
        .padding(.vertical, Space.s1)
        .foregroundStyle(color)
        .background(fill, in: .rect(cornerRadius: 13))
    }

    private var color: Color { switch tone { case .overdue: .overdue; case .soon: .soon; case .booked: .ink; case .plain: .textQuiet } }
    private var fill: Color { switch tone { case .overdue: .overdueSoft; case .soon: .soonSoft; case .booked: .inkSoft; case .plain: .panel } }
}

/// Something the owner should look at before going on. Never a full card in red.
public struct WarningNote: View {
    let text: Text

    public init(_ text: Text) { self.text = text }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
            Image(systemName: "exclamationmark.circle").accessibilityHidden(true)
            text
        }
        .font(.detail.weight(.medium))
        .padding(Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Color.overdue)
        .background(Color.overdueSoft, in: .rect(cornerRadius: Radius.md))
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

    /// Around rows with a line between them.
    public func rowsCard() -> some View {
        padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s1)
            .overlay { RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Color.line) }
            .background(Color.surface, in: .rect(cornerRadius: Radius.lg))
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
