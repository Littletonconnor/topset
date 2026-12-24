import Foundation
import Store
import Training

/// Where a lifter trains, as Find my program asks it.
enum TrainingPlace: CaseIterable {
    case gym
    case home
    case both

    /// Where they said before; a gym with everything until they do.
    @MainActor
    init(_ athlete: Athlete?) {
        let names = Set((athlete?.gyms ?? []).map(\.name))
        switch (names.contains(GymType.home.title), names.contains { $0 != GymType.home.title }) {
        case (true, true): self = .both
        case (true, false): self = .home
        default: self = .gym
        }
    }

    var title: String {
        switch self {
        case .gym: String(localized: "At a gym")
        case .home: String(localized: "At home")
        case .both: String(localized: "Both")
        }
    }

    /// Changes the lifter's gyms to match, and the steps weights go up in with
    /// them. The same answer as before changes nothing, so a gym they set up stays as it is.
    @MainActor
    func save(for athlete: Athlete, in profile: Profile) {
        guard self != TrainingPlace(athlete) else { return }
        let stepsFollow = profile.stepsFollowGym(athlete)
        profile.setGyms(commercial: self != .home, home: self != .gym, for: athlete)
        if stepsFollow { profile.useGymSteps(for: athlete) }
    }
}
