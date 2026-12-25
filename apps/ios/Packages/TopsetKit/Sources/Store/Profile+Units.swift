import Foundation
import SwiftData
import Training

extension WeightUnit {
    /// The unit a new lifter starts with: pounds where the region measures in
    /// US units, kilograms elsewhere.
    public static func forRegion(_ locale: Locale) -> WeightUnit {
        locale.measurementSystem == .us ? .pounds : .kilograms
    }
}

extension Profile {
    /// The gym weights round to: the lifter's default one, or the usual plates.
    public var gym: GymInput { current()?.defaultGym?.input ?? WeightUnit.current.standardGym }

    /// Switches the unit loads read in. Logged sets keep their values; gyms and
    /// weight steps move to the nearest usual equipment in the new unit, so a
    /// lifter who switches to kilograms gets a 20 kg bar and kilogram plates.
    public func setUnits(_ unit: WeightUnit, for athlete: Athlete) {
        let preferences = preferences(of: athlete)
        guard preferences.units != unit else { return }
        preferences.units = unit
        let steps = unit.loadSteps
        preferences.stepBarbellLb = unit.nearest(preferences.stepBarbellLb, in: steps)
        preferences.stepDumbbellLb = unit.nearest(preferences.stepDumbbellLb, in: steps)
        preferences.stepMachineLb = unit.nearest(preferences.stepMachineLb, in: steps)
        preferences.stepCableLb = unit.nearest(preferences.stepCableLb, in: steps)
        for gym in athlete.gyms { gym.convert(to: unit) }
        // Each lift's line about its next load was written in the old unit; its next workout writes a new one.
        for stats in Diagnostics.attempt({ try context.fetch(FetchDescriptor<ExerciseStats>()) }) ?? [] {
            stats.because = ""
        }
        // The screens follow the saved preference (RootView), so this stays a plain write.
        save()
        Diagnostics.note("units changed", area: "settings", ["units": .name(unit.rawValue)])
    }
}

extension Profile {
    /// True while the lifter's weight steps are the ones their gym gives
    /// (or the usual ones), so a change of gym carries them along.
    public func stepsFollowGym(_ athlete: Athlete, gym: GymInput? = nil) -> Bool {
        let preferences = preferences(of: athlete)
        let unit = preferences.units
        let gym = gym ?? athlete.defaultGym?.input ?? unit.standardGym
        return preferences.steps == unit.steps(for: gym) || preferences.steps == unit.standardSteps
    }

    /// Sets the weight steps to what the default gym gives, as You › Weights, rest and effort
    /// does with Set my own off, and as a gym change does while they follow it.
    public func useGymSteps(for athlete: Athlete) {
        let preferences = preferences(of: athlete)
        let unit = preferences.units
        let steps = unit.steps(for: athlete.defaultGym?.input ?? unit.standardGym)
        guard preferences.steps != steps else { return }
        preferences.stepBarbellLb = steps.barbell
        preferences.stepDumbbellLb = steps.dumbbell
        preferences.stepMachineLb = steps.machine
        preferences.stepCableLb = steps.cable
        save()
    }
}
