import SwiftUI

/// A pet's colour together with the text that can be read on it.
public struct PetColor {
    public let fill: Color
    public let text: Color
    /// A colour the owner mixed can be as light or as dark as the screen, so a card in it needs an edge.
    let isOwn: Bool
    /// What the clock and the buttons of the phone need to be readable on it. Ours follow light and dark by themselves, a mixed one stays as it is.
    public let bars: ColorScheme?

    public static func ready(_ fill: Color) -> PetColor { PetColor(fill: fill, text: .text, isOwn: false, bars: nil) }

    public static func own(red: UInt8, green: UInt8, blue: UInt8, whiteText: Bool) -> PetColor {
        PetColor(fill: Color(.sRGB, red: Double(red) / 255, green: Double(green) / 255, blue: Double(blue) / 255), text: whiteText ? .white : .black, isOwn: true, bars: whiteText ? .dark : .light)
    }
}

extension View {
    /// A line inside a card, on its pet's colour.
    public func row(_ color: PetColor) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.tile)
        return padding(Space.s3)
            .foregroundStyle(color.text)
            .background(color.fill, in: shape)
            .overlay { if color.isOwn { shape.strokeBorder(Color.line) } }
            .contentShape(.rect)
    }

    public func card(_ color: PetColor) -> some View {
        card(color.fill)
            .foregroundStyle(color.text)
            .overlay { if color.isOwn { RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Color.line) } }
    }
}
