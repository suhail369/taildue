import Foundation

/// What weights are typed and shown in. They are always stored in whole grams.
public enum WeightUnit: String, Codable, CaseIterable, Sendable {
    case kg, lb

    /// Digits after the point. Whole grams give back every number with this many digits exactly as it was typed.
    public var decimals: Int { self == .kg ? 3 : 2 }

    /// Whole numbers, because they add up without rounding errors.
    public func thousandths(_ grams: Int) -> Int {
        // A pound is exactly 453.59237 grams.
        self == .kg ? grams : Int((Double(grams) / 4.535_923_7).rounded()) * 10
    }

    public func amount(_ grams: Int) -> Decimal { Decimal(thousandths(grams)) / 1000 }

    // MARK: Typing

    /// The text of a field that already holds a weight.
    public func text(_ grams: Int, separator: String) -> String {
        let all = thousandths(grams), part = String(String(all % 1000 + 1000).dropFirst())
        let digits = part.replacing(/0+$/, with: "")
        return digits.isEmpty ? "\(all / 1000)" : "\(all / 1000)\(separator)\(digits)"
    }

    /// The text of the field after a change. What cannot be a weight, such as a second point, is not taken.
    /// A comma and a point mean the same, because a keyboard can offer the one that the phone's region does not use.
    public func typed(_ new: String, after old: String, separator: String) -> String {
        var whole = "", part: String?
        for character in new where !character.isWhitespace {
            if let digit = character.wholeNumberValue, (0...9).contains(digit) {
                if part == nil { whole += "\(digit)" } else { part? += "\(digit)" }
            } else if part == nil, [".", ",", "٫"].contains(character) {
                part = ""
            } else {
                return old
            }
        }
        // "05" is 5, and ".5" is 0.5.
        let isEmpty = whole.isEmpty && part == nil
        whole = String(whole.drop { $0 == "0" })
        if whole.isEmpty, !isEmpty { whole = "0" }
        guard whole.count <= 4, (part ?? "").count <= decimals else { return old }
        return whole + (part.map { separator + $0 } ?? "")
    }

    /// Nil for an empty field and for zero.
    public func grams(in text: String) -> Int? {
        let parts = text.split(maxSplits: 1, omittingEmptySubsequences: false) { !$0.isASCII || !$0.isNumber }
        guard let whole = parts.first.flatMap({ Int($0) }), let part = Int((parts.count > 1 ? parts[1] : "").padding(toLength: 3, withPad: "0", startingAt: 0)) else { return nil }
        let thousandths = whole * 1000 + part
        let grams = self == .kg ? thousandths : Int((Double(thousandths) * 0.453_592_37).rounded())
        return Weight.possible.contains(grams) ? grams : nil
    }
}
