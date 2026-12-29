import SwiftUI

/// The animals that are drawn so far. `design-system/make_animals.py` makes the pictures.
public enum Animal: String, CaseIterable, Sendable {
    case dog, cat

    enum Pose: String, CaseIterable {
        case face
        /// The face with a white cut edge.
        case sticker
        /// Laid over the edge of a card, so that the animal seems to hold it.
        case paws
        case sit
        /// Sitting with its eyes closed and one paw up, for something that worked out.
        case wave
    }

    /// The name of the pet always stands near it, so the picture itself is not read out.
    func picture(_ pose: Pose) -> some View { Image(decorative: "\(rawValue)-\(pose.rawValue)", bundle: .module).resizable().scaledToFit() }
}
