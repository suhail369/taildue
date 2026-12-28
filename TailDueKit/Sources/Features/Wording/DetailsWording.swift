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
        case .day: count == 0 ? String(localized: "born today") : count == 1 ? String(localized: "1 day") : String(localized: "\(count) days")
        case .week: count == 1 ? String(localized: "1 week") : String(localized: "\(count) weeks")
        case .month where isAbout: count == 0 ? String(localized: "less than 1 month") : count == 1 ? String(localized: "about 1 month") : String(localized: "about \(count) months")
        case .month: count == 1 ? String(localized: "1 month") : String(localized: "\(count) months")
        case .year where isAbout: count == 0 ? String(localized: "less than 1 year") : count == 1 ? String(localized: "about 1 year") : String(localized: "about \(count) years")
        case .year: count == 1 ? String(localized: "1 year") : String(localized: "\(count) years")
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
