import Foundation

/// What looks odd about a microchip number. The owner can save it all the same, because old and foreign chips differ.
public enum ChipNumber {
    public enum Doubt: Equatable, Sendable { case notOnlyDigits, length(Int) }

    /// Chips have 15 digits. Older ones have 9 or 10.
    public static func doubt(about text: String) -> Doubt? {
        let number = text.filter { !$0.isWhitespace && $0 != "-" }
        guard number.allSatisfy({ $0.wholeNumberValue.map((0...9).contains) == true }) else { return .notOnlyDigits }
        return [0, 9, 10, 15].contains(number.count) ? nil : .length(number.count)
    }
}
