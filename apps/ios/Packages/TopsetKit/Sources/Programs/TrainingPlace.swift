import Foundation
import Store
import Training

/// Where a lifter trains, as Find my program asks it.
enum TrainingPlace: CaseIterable {
    case gym
    case home

    /// What their gym's equipment says; a gym with everything until they have one.
    @MainActor
    init(_ athlete: Athlete?) {
        self = athlete?.defaultGym?.isAtHome == true ? .home : .gym
    }

    var title: String {
        switch self {
        case .gym: String(localized: "At a gym")
        case .home: String(localized: "At home")
        }
    }

    /// Changes their gym's equipment to match, and the steps weights go up in with it. The same answer as before
    /// changes nothing, so a gym they set up stays as it is.
    @MainActor
    func save(for athlete: Athlete, in profile: Profile) {
        guard self != TrainingPlace(athlete) else { return }
        let stepsFollow = profile.stepsFollowGym(athlete)
        profile.trains(atHome: self == .home, for: athlete)
        if stepsFollow { profile.useGymSteps(for: athlete) }
    }
}
