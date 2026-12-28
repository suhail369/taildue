// Written by design-system/make_swift_tokens.py from tokens.json. Change the token there, not here.
import SwiftUI

nonisolated extension Color {
    /// Screen background.
    public static let ground = Color(light: 0xFFFFFF, dark: 0x121018)
    /// Cards, sheets and list rows on ground. In light mode a card is set apart by a line border, not by shade.
    public static let surface = Color(light: 0xFFFFFF, dark: 0x1D1A27)
    /// Text fields, wells and quiet blocks inside a screen or card.
    public static let panel = Color(light: 0xF5F4FA, dark: 0x292536)
    /// Decorative hairlines and card borders. Never the only sign that something can be tapped.
    public static let line = Color(light: 0xE4E1EE, dark: 0x3A3548)
    /// Borders of controls: text fields, unselected choices, empty dose nodes. 3:1 on ground, surface and panel.
    public static let lineStrong = Color(light: 0x857F99, dark: 0x8F89A6)
    /// Titles, body and numbers on ground, surface, panel, every pet colour and every soft status colour.
    public static let text = Color(light: 0x1E1A2E, dark: 0xF3F1FA)
    /// Supporting lines on ground, surface and panel. On a pet colour use text instead.
    public static let textQuiet = Color(light: 0x5F5A73, dark: 0xB3AEC6)
    /// The one action colour: main button, links, selected choices, progress, focus ring. Text and icons on ground, surface, panel and ink-soft.
    public static let ink = Color(light: 0x4A3BCB, dark: 0xADA4FF)
    /// Text and icons on ink.
    public static let onInk = Color(light: 0xFFFFFF, dark: 0x17123F)
    /// Second button, selected choice, Booked tag.
    public static let inkSoft = Color(light: 0xECE9FF, dark: 0x2F2960)
    /// Full-screen colour, first launch only.
    public static let inkDeep = Color(light: 0x2C2478, dark: 0x2A2270)
    /// Text and icons on ink-deep.
    public static let onDeep = Color(light: 0xFFFFFF, dark: 0xFFFFFF)
    /// Given: text and icon on ground, surface and given-soft.
    public static let given = Color(light: 0x1A7452, dark: 0x74D8A9)
    /// Fill of the Given tag.
    public static let givenSoft = Color(light: 0xDDF3E8, dark: 0x17382A)
    /// Due soon and Due today: text and icon on ground, surface and soon-soft.
    public static let soon = Color(light: 0x8A5500, dark: 0xF3C063)
    /// Fill of the Due soon and Due today tags.
    public static let soonSoft = Color(light: 0xFDEFCB, dark: 0x3D2F0F)
    /// Overdue and errors: text and icon on ground, surface and overdue-soft. Never a full card or screen.
    public static let overdue = Color(light: 0xB72C26, dark: 0xFF9D95)
    /// Fill of the Overdue tag and of an error message.
    public static let overdueSoft = Color(light: 0xFDE4E1, dark: 0x4B1F1D)
    /// A pet's own colour, chosen when the pet is added. Text on it is always text.
    public static let petSky = Color(light: 0xCBE8FB, dark: 0x1F4459)
    /// A pet's own colour. Text on it is always text.
    public static let petLilac = Color(light: 0xE3D5FB, dark: 0x443463)
    /// A pet's own colour. Text on it is always text.
    public static let petRose = Color(light: 0xFAD3E4, dark: 0x5A2F46)
    /// A pet's own colour. Text on it is always text.
    public static let petSand = Color(light: 0xEFE4CF, dark: 0x4C412D)
    /// A pet's own colour. Text on it is always text.
    public static let petSlate = Color(light: 0xD8DEE9, dark: 0x3A4152)
    /// The dose sticker. It stays light in dark mode, like the real label.
    public static let paper = Color(light: 0xFFFFFF, dark: 0xECE9F4)
    /// Text on paper.
    public static let onPaper = Color(light: 0x1E1A2E, dark: 0x1E1A2E)
    /// Labels on paper.
    public static let onPaperQuiet = Color(light: 0x5A556C, dark: 0x5A556C)
    /// The Given stamp on paper. Same in both modes, because the paper stays light.
    public static let stamp = Color(light: 0x4A3BCB, dark: 0x4A3BCB)
    /// Fill of a short message with Undo.
    public static let toast = Color(light: 0x1E1A2E, dark: 0xF3F1FA)
    /// Text on toast.
    public static let onToast = Color(light: 0xFFFFFF, dark: 0x1E1A2E)
    /// The Undo button on toast.
    public static let toastAction = Color(light: 0xC3BCFF, dark: 0x4A3BCB)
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
    /// Dose stickers and photos.
    public static let sm: CGFloat = 10
    /// Buttons, text fields, choices.
    public static let md: CGFloat = 14
    /// Cards.
    public static let lg: CGFloat = 20
    /// Top corners of sheets.
    public static let xl: CGFloat = 32
    /// Tags, pet badges, dose nodes.
    public static let full: CGFloat = 999
}
