import SwiftUI

/// One ready colour.
public struct Swatch: View {
    let color: Color
    let isOn: Bool

    public init(_ color: Color, isOn: Bool) { (self.color, self.isOn) = (color, isOn) }

    public var body: some View { SwatchFace(fill: AnyShapeStyle(color), mark: isOn ? "checkmark" : nil, markColor: .text, isOn: isOn) }
}

/// Opens the phone's own colour picker. It shows every colour until the owner has mixed one.
public struct OwnSwatch: View {
    @Binding var color: Color
    let markColor: Color
    let isOn: Bool
    @State private var isMixing = false

    public init(color: Binding<Color>, markColor: Color, isOn: Bool) {
        (self.markColor, self.isOn) = (markColor, isOn)
        _color = color
    }

    public var body: some View {
        Button { isMixing = true } label: {
            SwatchFace(fill: isOn ? AnyShapeStyle(color) : AnyShapeStyle(AngularGradient(colors: [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .pink, .red], center: .center)),
                       mark: isOn ? "checkmark" : "plus", markColor: isOn ? markColor : .white, isOn: isOn)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isMixing) { ColorMixer(color: $color).ignoresSafeArea().presentationDetents([.fraction(0.75), .large]) }
    }
}

private struct SwatchFace: View {
    let fill: AnyShapeStyle
    let mark: String?
    let markColor: Color
    let isOn: Bool

    var body: some View {
        Circle().fill(fill)
            .overlay { Circle().strokeBorder(isOn ? Color.ink : .lineStrong, lineWidth: isOn ? 3 : 1.5) }
            .overlay { if let mark { Image(systemName: mark).font(.system(size: 18, weight: .semibold)).foregroundStyle(markColor).accessibilityHidden(true) } }
            .frame(width: 48, height: 48)
    }
}
