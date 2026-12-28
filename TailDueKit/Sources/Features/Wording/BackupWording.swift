import DesignSystem
import Domain
import SwiftUI

extension Date {
    /// Such as "28 December 2026 at 09:41".
    var dayAndTime: String { formatted(date: .long, time: .shortened) }
}

extension BackupMachine.Trouble {
    /// What happened, and what the owner can do about it.
    var text: Text {
        switch self {
        case .notUsable: Text("The app could not use that folder. Choose another one.")
        case .folderGone: Text("The folder is no longer there, or the app may not use it any more. Choose a folder again.")
        case .noRoom: Text("There is no space left for the copy. Free up some space, then try again.")
        case .unknown: Text("The copy did not reach the folder. Try again, or choose another folder.")
        }
    }

    /// Trying again helps only when the folder is still there.
    var needsFolder: Bool { self == .notUsable || self == .folderGone }
}

extension BackupMachine.State {
    var status: Text {
        if isSaving { return Text("Saving a copy") }
        return last.map { Text("Last copy: \($0.made.dayAndTime)") } ?? Text("No copy saved yet")
    }
}

extension RestoreMachine.Trouble {
    var text: Text {
        switch self {
        case .notABackup: Text("This file is not a TailDue backup. Nothing was changed.")
        case .tooNew: Text("This backup was made by a newer version of TailDue. Update the app, then try again. Nothing was changed.")
        case .damaged: Text("This backup is damaged. Nothing was changed. Try an older one.")
        case .noCopies: Text("There are no TailDue copies in this folder. Choose the folder that has files such as “2026-12-28 TailDue”.")
        case .cannotOpen: Text("The backup could not be opened. If it is in iCloud Drive, check your connection, then try again.")
        case .notReplaced: Text("Could not restore. Nothing was changed. Free up some space, then try again.")
        }
    }
}

extension BackupName {
    /// A second file of one day gets its number, as in its name.
    var title: Text { number == 1 ? Text(verbatim: day.long) : Text(verbatim: "\(day.long) (\(number))") }
}

extension Records {
    func doseCount(of pet: UUID) -> Text {
        let count = items(of: pet).reduce(0) { $0 + doses(of: $1.id).count }
        return count == 0 ? Text("No dose recorded yet") : count == 1 ? Text("1 dose") : Text("\(count) doses")
    }

    /// Said before a restore, about what is on the phone now.
    var isReplaced: Text {
        pets.count == 1 ? Text("This replaces everything on this phone, including \(pets.values.first!.name). What is here now is kept, and you can bring it back in Backup.")
            : Text("This replaces everything on this phone, including your \(pets.count) pets. What is here now is kept, and you can bring it back in Backup.")
    }

    /// In the order the owner knows from the Pets tab.
    var petsByName: [Pet] { pets.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending } }
}
