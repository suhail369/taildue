import Foundation

/// A pet's colour: one of ours, which has a light and a dark version, or exactly the one the owner mixed.
public enum PetTint: Hashable, Sendable {
    case sky, lilac, rose, sand, slate
    case own(OwnColor)

    public static let ready: [PetTint] = [.sky, .lilac, .rose, .sand, .slate]

    /// How it is stored: a name such as "sky", or "#1E90FF".
    public var text: String {
        switch self {
        case .sky: "sky"
        case .lilac: "lilac"
        case .rose: "rose"
        case .sand: "sand"
        case .slate: "slate"
        case .own(let color): color.hex
        }
    }

    public init?(text: String) {
        if let ready = PetTint.ready.first(where: { $0.text == text }) { self = ready; return }
        guard let color = OwnColor(hex: text) else { return nil }
        self = .own(color)
    }
}

extension PetTint: Codable {
    public init(from decoder: any Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        self = PetTint(text: text) ?? .slate
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
}

public struct OwnColor: Hashable, Sendable {
    public let red, green, blue: UInt8

    public init(red: UInt8, green: UInt8, blue: UInt8) { (self.red, self.green, self.blue) = (red, green, blue) }

    /// From 0 to 1. A phone with a wide colour screen can give values outside that.
    public static func mixed(red: Double, green: Double, blue: Double) -> OwnColor {
        func byte(_ part: Double) -> UInt8 { UInt8((min(max(part, 0), 1) * 255).rounded()) }
        return OwnColor(red: byte(red), green: byte(green), blue: byte(blue))
    }

    public init?(hex: String) {
        guard hex.count == 7, hex.hasPrefix("#"), hex.dropFirst().allSatisfy(\.isHexDigit), let value = UInt32(hex.dropFirst(), radix: 16) else { return nil }
        self.init(red: UInt8(value >> 16 & 0xFF), green: UInt8(value >> 8 & 0xFF), blue: UInt8(value & 0xFF))
    }

    public var hex: String {
        "#" + [red, green, blue].map { part in
            let text = String(part, radix: 16, uppercase: true)
            return part < 16 ? "0" + text : text
        }.joined()
    }

    /// The owner may pick any colour, so the text on it turns white or black, whichever is easier to read.
    public var needsWhiteText: Bool { contrast(withWhiteText: true) > contrast(withWhiteText: false) }

    public func contrast(withWhiteText white: Bool) -> Double {
        func linear(_ part: UInt8) -> Double {
            let value = Double(part) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        let light = 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
        return white ? 1.05 / (light + 0.05) : (light + 0.05) / 0.05
    }
}
