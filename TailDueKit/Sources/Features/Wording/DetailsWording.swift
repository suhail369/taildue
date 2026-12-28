import Domain
import Foundation
import SwiftUI

extension Birth {
    /// "14 June 2022", "June 2022" or "2022".
    var words: String {
        switch self {
        case .day(let day): day.long
        case .month(let month, let year): Day(year, month, 1).monthAndYear
        case .year(let year): Day(year, 1, 1).yearOnly
        }
    }
}

extension Age {
    /// Stands after "Dog, " and after "Age: ".
    var words: String {
        switch unit {
        case .day: count == 0 ? String(spoken: "born today") : count == 1 ? String(spoken: "1 day") : String(spoken: "\(count) days")
        case .week: count == 1 ? String(spoken: "1 week") : String(spoken: "\(count) weeks")
        case .month where isAbout: count == 0 ? String(spoken: "less than 1 month") : count == 1 ? String(spoken: "about 1 month") : String(spoken: "about \(count) months")
        case .month: count == 1 ? String(spoken: "1 month") : String(spoken: "\(count) months")
        case .year where months > 0: yearsAndMonths
        case .year where isAbout: count == 0 ? String(spoken: "less than 1 year") : count == 1 ? String(spoken: "about 1 year") : String(spoken: "about \(count) years")
        case .year: count == 1 ? String(spoken: "1 year") : String(spoken: "\(count) years")
        }
    }

    private var yearsAndMonths: String {
        switch (count, months, isAbout) {
        case (1, 1, false): String(spoken: "1 year and 1 month")
        case (1, _, false): String(spoken: "1 year and \(months) months")
        case (_, 1, false): String(spoken: "\(count) years and 1 month")
        case (_, _, false): String(spoken: "\(count) years and \(months) months")
        case (1, 1, true): String(spoken: "about 1 year and 1 month")
        case (1, _, true): String(spoken: "about 1 year and \(months) months")
        case (_, 1, true): String(spoken: "about \(count) years and 1 month")
        case (_, _, true): String(spoken: "about \(count) years and \(months) months")
        }
    }
}

extension ChipNumber.Doubt {
    var text: Text {
        switch self {
        case .notOnlyDigits: Text("Most chip numbers have only digits. Check it, or save it as it is.")
        case .length(1): Text("This has 1 digit. Most chips have 15. Check it, or save it as it is.")
        case .length(let count): Text("This has \(count) digits. Most chips have 15. Check it, or save it as it is.")
        }
    }
}
