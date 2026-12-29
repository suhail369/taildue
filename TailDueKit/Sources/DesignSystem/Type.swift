import SwiftUI

/// Apple's own text styles, so every size follows the owner's setting and Hindi gets its extra line height.
extension Font {
    public static let screenTitle = Font.system(.largeTitle, design: .rounded, weight: .heavy)
    /// At the top of its own page.
    public static let petName = Font.system(.largeTitle, design: .rounded, weight: .heavy)
    public static let question = Font.system(.title, design: .rounded, weight: .heavy)
    public static let cardTitle = Font.system(.title2, design: .rounded, weight: .heavy)
    public static let rowTitle = Font.system(.headline, design: .rounded, weight: .bold)
    public static let figure = Font.system(.headline, design: .rounded, weight: .bold).monospacedDigit()
    public static let detail = Font.subheadline
    public static let tag = Font.footnote.weight(.semibold)
}

nonisolated extension Color {
    init(light: UInt32, dark: UInt32) {
        #if canImport(UIKit)
        self.init(uiColor: UIColor { UIColor($0.userInterfaceStyle == .dark ? Color(hex: dark) : Color(hex: light)) })
        #else
        self.init(hex: light)
        #endif
    }

    private init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
