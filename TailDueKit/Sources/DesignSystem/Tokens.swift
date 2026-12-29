// Written by design-system/make_swift_tokens.py from tokens.json. Change the token there, not here.
import SwiftUI

nonisolated extension Color {
    /// Screen background: cream, and night in dark mode.
    public static let ground = Color(light: 0xFFF8EA, dark: 0x171330)
    /// Cards, sheets and list rows on ground.
    public static let surface = Color(light: 0xFFFFFF, dark: 0x2A2450)
    /// Text fields, wells and quiet blocks inside a screen or card.
    public static let panel = Color(light: 0xF5EEDD, dark: 0x37306A)
    /// Decorative hairlines and card borders. Never the only sign that something can be tapped.
    public static let line = Color(light: 0xF0E4CB, dark: 0x3F3773)
    /// Borders of controls: text fields, unselected choices, empty dose nodes. 3:1 on ground, surface and panel.
    public static let lineStrong = Color(light: 0x857F99, dark: 0x9A92BD)
    /// Titles, body and numbers on ground, surface, panel, every pet colour and every soft status colour.
    public static let text = Color(light: 0x211A3B, dark: 0xF6F2FF)
    /// Supporting lines on ground, surface and panel. On a pet colour use text instead.
    public static let textQuiet = Color(light: 0x5E5775, dark: 0xC3BBDD)
    /// The one action colour, for words, icons, borders of what is selected, progress and the focus ring. On ground, surface, panel and ink-soft.
    public static let ink = Color(light: 0x5B3DF5, dark: 0xC2B6FF)
    /// Text and icons on action.
    public static let onInk = Color(light: 0xFFFFFF, dark: 0xFFFFFF)
    /// The action colour as a fill: main button, selected choices, ticks. Text on it is on-ink.
    public static let action = Color(light: 0x5B3DF5, dark: 0x6A4DFF)
    /// The edge below a main button. Decorative.
    public static let actionEdge = Color(light: 0x3E22C9, dark: 0x3A20B8)
    /// Second button, selected choice, Booked tag.
    public static let inkSoft = Color(light: 0xEBE6FF, dark: 0x443A86)
    /// The edge below a second button. Decorative.
    public static let inkSoftEdge = Color(light: 0xD5CCFF, dark: 0x2B2263)
    /// Full-screen colour, first launch only.
    public static let inkDeep = Color(light: 0x2C2478, dark: 0x2A2270)
    /// Text and icons on ink-deep.
    public static let onDeep = Color(light: 0xFFFFFF, dark: 0xFFFFFF)
    /// Given: text and icon on ground, surface and given-soft.
    public static let given = Color(light: 0x1A7452, dark: 0x74D8A9)
    /// Fill of the Given tag.
    public static let givenSoft = Color(light: 0xDDF3E8, dark: 0x17382A)
    /// Due soon and Due today: text and icon on ground, surface and soon-soft.
    public static let soon = Color(light: 0x7A4B00, dark: 0xFFDD8A)
    /// Fill of the Due soon and Due today tags.
    public static let soonSoft = Color(light: 0xFFE9B0, dark: 0x4D3A10)
    /// Overdue and errors: text and icon on ground, surface and overdue-soft. Never a full card or screen.
    public static let overdue = Color(light: 0xB3261E, dark: 0xFFB0A6)
    /// Fill of the Overdue tag and of an error message.
    public static let overdueSoft = Color(light: 0xFFE3DE, dark: 0x5E2430)
    /// A pet's own colour, chosen when the pet is added. Text on it is always text.
    public static let petSky = Color(light: 0x9AD8FF, dark: 0x1D4C7A)
    /// A pet's own colour. Text on it is always text.
    public static let petLilac = Color(light: 0xD3C4FF, dark: 0x4B3B8F)
    /// A pet's own colour. Text on it is always text.
    public static let petRose = Color(light: 0xFFB9D6, dark: 0x74305A)
    /// A pet's own colour. Text on it is always text.
    public static let petSand = Color(light: 0xFFDB8F, dark: 0x6B4F0E)
    /// A pet's own colour. Text on it is always text.
    public static let petSlate = Color(light: 0xD3DAEA, dark: 0x3F4866)
    /// The weight on a pet's page. Text on it is text.
    public static let tileGreen = Color(light: 0xB9F0C4, dark: 0x1F6249)
    /// The vet on a pet's page. Text on it is text.
    public static let tileYellow = Color(light: 0xFFDB70, dark: 0x6B4F0E)
    /// The vaccination card on a pet's page. Text on it is text.
    public static let tilePink = Color(light: 0xFFB9D6, dark: 0x74305A)
    /// The dose sticker and its cut edge. The same in dark mode, like the real label.
    public static let paper = Color(light: 0xFFFFFF, dark: 0xFFFFFF)
    /// Text and the outline on paper.
    public static let onPaper = Color(light: 0x211A3B, dark: 0x211A3B)
    /// Labels on paper.
    public static let onPaperQuiet = Color(light: 0x5A556C, dark: 0x5A556C)
    /// The Given stamp on paper. Same in both modes, because the paper stays light.
    public static let stamp = Color(light: 0x5B3DF5, dark: 0x5B3DF5)
    /// Fill of a short message with Undo.
    public static let toast = Color(light: 0x211A3B, dark: 0xF6F2FF)
    /// Text on toast.
    public static let onToast = Color(light: 0xFFFFFF, dark: 0x211A3B)
    /// The Undo button on toast.
    public static let toastAction = Color(light: 0xC3BCFF, dark: 0x5B3DF5)
    /// Top of the sky.
    public static let parkSky = Color(light: 0x5CC4FF, dark: 0x17124A)
    /// The sky above the hills.
    public static let parkSkyLow = Color(light: 0xC9EEFF, dark: 0x4B3CA8)
    /// Top of the evening sky, after a dose is recorded.
    public static let parkGold = Color(light: 0xFFB52E, dark: 0x3A1B5C)
    /// The evening sky above the hills.
    public static let parkGoldLow = Color(light: 0xFFE9A8, dark: 0x8A3F63)
    /// The sun, and the moon in dark mode.
    public static let parkSun = Color(light: 0xFFD23F, dark: 0xFFF0B8)
    /// Clouds.
    public static let parkCloud = Color(light: 0xFFFFFF, dark: 0x6E60C4)
    /// The hill at the back.
    public static let parkFar = Color(light: 0x8FDC7C, dark: 0x2F7A5C)
    /// The hill in the middle.
    public static let parkMid = Color(light: 0x55C46B, dark: 0x1F6249)
    /// The hill in front.
    public static let parkNear = Color(light: 0x34B061, dark: 0x174C3A)
    /// Crown of a tree, and stem of a flower.
    public static let parkTree = Color(light: 0x1FA463, dark: 0x14573F)
    /// Light spots on a tree.
    public static let parkLeaf = Color(light: 0x5FD08F, dark: 0x1F7354)
    /// Trunk of a tree.
    public static let parkTrunk = Color(light: 0x8A5A3C, dark: 0x5F4538)
    /// The path between the doses.
    public static let path = Color(light: 0xEBD9AE, dark: 0x4A3F7A)
    /// Steps on the path.
    public static let pathDots = Color(light: 0xFFFFFF, dark: 0x8F83E0)
    /// Top of the small calendar leaf, with the month in on-ink.
    public static let leafTop = Color(light: 0xC9302A, dark: 0xC9302A)
}

nonisolated public enum Space {
    /// Between an icon and its word in a tag.
    public static let s1: CGFloat = 4
    /// Between a title and its second line; between tags.
    public static let s2: CGFloat = 8
    /// Between cards in a list; between a badge and its text.
    public static let s3: CGFloat = 12
    /// Padding inside cards and fields.
    public static let s4: CGFloat = 16
    /// Screen side margin.
    public static let s5: CGFloat = 20
    /// Between a question and its choices.
    public static let s6: CGFloat = 24
    /// Between sections of a screen.
    public static let s8: CGFloat = 32
    /// Smallest size of anything that can be tapped.
    public static let target: CGFloat = 44
    /// Smallest height of a full-width button. It grows with the text size.
    public static let buttonHeight: CGFloat = 54
}

nonisolated public enum Radius {
    /// Photos.
    public static let sm: CGFloat = 12
    /// Text fields, choices and stickers.
    public static let md: CGFloat = 18
    /// Buttons. Half their smallest height, so a button with one line is fully round.
    public static let button: CGFloat = 27
    /// Something coloured inside a page or a card: a fact, a line of a trip, a chip.
    public static let tile: CGFloat = 22
    /// Cards.
    public static let lg: CGFloat = 28
    /// Top corners of sheets.
    public static let xl: CGFloat = 32
    /// Tags, pet badges, dose nodes.
    public static let full: CGFloat = 999
}
