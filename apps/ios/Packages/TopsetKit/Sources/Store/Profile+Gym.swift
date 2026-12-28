import SwiftData
import Training

/// The lifter's one gym: where they train, and which exercises it has.
extension Profile {
    /// Where they train, from Find my program: a gym's equipment, or a home gym's. A heaviest dumbbell they set
    /// themselves stays.
    public func trains(atHome: Bool, for athlete: Athlete) {
        let gym = defaultGym(of: athlete)
        let full = preferences(of: athlete).units.standardGym.dumbbells.maxLb
        if gym.dumbbellMaxLb == (atHome ? full : full / 2) { gym.dumbbellMaxLb = atHome ? full / 2 : full }
        gym.becomes(atHome ? .home : .commercial)
        save()
    }

    /// The lifts in the lifter's gym.
    public var gymLifts: GymLifts { GymLifts(current()?.defaultGym) }

    /// Adds a lift they took out back to their gym, from a search that names it. Answers the gym's lifts after.
    @discardableResult
    public func addBack(_ exerciseID: String) -> GymLifts {
        guard let gym = current()?.defaultGym else { return GymLifts() }
        gym.lifts.add([exerciseID])
        save()
        return gym.lifts
    }

    /// A lifter has one gym. A phone or an account from before 28 December 2026 can hold several: the one weights
    /// snapped to stays, and takes the usual name unless the lifter gave it one of their own.
    public func keepOneGym(of athlete: Athlete) {
        guard let gym = athlete.defaultGym else { return }
        let others = athlete.gyms.filter { $0.id != gym.id }
        let isUnnamed = gym.name == "Commercial gym"
        guard !others.isEmpty || !gym.isDefault || isUnnamed else { return }
        athlete.gyms = [gym]
        for other in others { context.delete(other) }
        gym.isDefault = true
        if isUnnamed { gym.name = Gym.usualName }
        save()
        Diagnostics.note("kept one gym", area: "profile", ["removed": .int(others.count)])
    }
}
