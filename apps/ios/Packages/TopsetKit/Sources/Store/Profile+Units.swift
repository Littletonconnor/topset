import Foundation
import Training

extension WeightUnit {
    /// The unit a new lifter starts with: pounds where the region measures in
    /// US units, kilograms elsewhere.
    public static func forRegion(_ locale: Locale) -> WeightUnit {
        locale.measurementSystem == .us ? .pounds : .kilograms
    }
}

extension Profile {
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
        // The screens follow the saved preference (RootView), so this stays a plain write.
        save()
        Diagnostics.note("units changed", area: "settings", ["units": .name(unit.rawValue)])
    }
}
