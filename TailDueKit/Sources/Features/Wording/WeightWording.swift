import Domain
import Foundation
import SwiftUI

extension WeightUnit {
    /// Pounds or kilograms, as set on the phone under Language & Region.
    static var ofThisPhone: WeightUnit { Locale.autoupdatingCurrent.measurementSystem == .us ? .lb : .kg }

    var symbol: Text { self == .kg ? Text("kg") : Text("lb") }
    var fieldLabel: Text { self == .kg ? Text("Weight in kilograms") : Text("Weight in pounds") }

    /// Such as "4.2 kg". The two never break onto separate lines.
    func text(_ grams: Int) -> String { text(amount(grams)) }

    private func text(_ amount: Decimal) -> String {
        let number = WeightUnit.number(amount)
        return self == .kg ? String(spoken: "\(number)\u{00a0}kg") : String(spoken: "\(number)\u{00a0}lb")
    }

    static func number(_ amount: Decimal) -> String { amount.formatted(.number.precision(.fractionLength(0...3)).locale(Speech.now.locale)) }

    /// Only what changed, never whether that is good.
    func change(from first: Weight, to last: Weight, today: Day) -> String {
        // Weighed twice on one day: there is nothing to say "since" about.
        if first.day == last.day { return last.day.long }
        let change = amount(last.grams) - amount(first.grams), day = first.day.long(from: today)
        return change == 0 ? String(spoken: "No change since \(day)")
            : change < 0 ? String(spoken: "Down \(text(-change)) since \(day)") : String(spoken: "Up \(text(change)) since \(day)")
    }
}

extension WeightSpan {
    var title: LocalizedStringKey {
        switch self {
        case .threeMonths: "3 months"
        case .year: "1 year"
        case .all: "All"
        }
    }

    /// When there are too few weights for a graph.
    func tooFew(_ shown: Int) -> Text {
        switch self {
        case .threeMonths: shown == 0 ? Text("No weights in the last 3 months.") : Text("No other weight in the last 3 months.")
        case .year: shown == 0 ? Text("No weights in the last year.") : Text("No other weight in the last year.")
        case .all: Text("The graph starts with the second weight.")
        }
    }
}
