import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The slot's load: a starting weight for a lift, the weight added to a
/// bodyweight lift, the weight held or carried, or an assisted lift's help.
extension SlotEditorSheet {
    var exercise: CatalogExercise? { Catalog.exercise(draft.exerciseID) }

    /// Holds without weight and cardio take no load.
    var takesLoad: Bool {
        switch exercise?.tracking {
        case .time, .distanceTime: false
        default: true
        }
    }

    var loadToggleTitle: LocalizedStringKey {
        if isAssisted { return "Set the help" }
        return isBodyweight ? "Add weight" : "Set a starting weight"
    }

    var loadFieldTitle: LocalizedStringKey {
        if isAssisted { return "Help" }
        return isBodyweight ? "Added" : "Weight"
    }

    /// This week's weight, for a lift that has one to open with.
    @ViewBuilder var weekWeight: some View {
        if let startLb = edit.weekStartLb {
            NumberField(
                isBodyweight ? "Added this week" : "Weight this week",
                value: Binding(get: { edit.weekLb ?? startLb }, set: { edit.weekLb = $0 }),
                unit: WeightUnit.current.symbol, scale: WeightUnit.current.fromPounds(1), in: 0...1500)
        }
    }

    /// The footer line under the sets and reps, for the range it plans.
    var rangeNote: String? {
        switch draft.target {
        case .percentOfE1RM: nil
        case .time: String(localized: "Add time each workout until every set reaches the top of the range.")
        case .distance: String(localized: "Each workout aims to beat the last.")
        default:
            draft.reps == nil
                ? nil
                : String(
                    localized: "Add reps each workout. Once every set hits the top of the range, add weight.")
        }
    }

    var hasLoad: Binding<Bool> {
        Binding(
            get: { draft.target.loadLb != nil },
            set: { on in draft.target = target(withLoad: on ? startingLoad : nil) }
        )
    }

    var load: Binding<Double> {
        Binding(
            get: { draft.target.loadLb ?? 0 },
            set: { lb in draft.target = target(withLoad: lb) }
        )
    }

    /// The target as it is, carrying `lb` (or no load): a hold or carry keeps
    /// its time or distance.
    private func target(withLoad lb: Double?) -> LoadTarget {
        switch draft.target {
        case .time(let seconds, let most, _):
            return .time(seconds: seconds, maxSeconds: most, loadLb: lb)
        case .distance(let metres, let most, _, let seconds):
            return .distance(meters: metres, maxMeters: most, loadLb: lb, seconds: seconds)
        default:
            if isAssisted { return lb.map { .assisted(assistLb: $0) } ?? .rpe }
            if isBodyweight { return .bodyweight(addedLb: lb) }
            return lb.map { .load(lb: $0) } ?? .rpe
        }
    }

    /// The load a switched-on toggle starts from: the slot's own, else
    /// nothing added, no help, or the empty bar.
    private var startingLoad: Double {
        if let lb = original.target.loadLb { return lb }
        if isBodyweight || isAssisted { return 0 }
        return Loads.snap(WeightUnit.current.bars[0], loadingType: loadingType, gym: WeightUnit.current.standardGym)
    }

    private var loadingType: LoadingType { exercise?.loadingType ?? .barbell }

    /// Push-ups, pull-ups, dips: weight is what's added to bodyweight.
    var isBodyweight: Bool { loadingType == .bodyweight && !isAssisted }

    var isAssisted: Bool { exercise?.tracking == .assistedReps }
}
