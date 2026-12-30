import Contracts
import Store
import Training

/// A lift's sets written one by one, each with a weight and reps of its own:
/// what the Sets and reps sheet starts them at, and how it changes them.
struct EachSet {
    /// What can be typed for one set.
    static let percents = 40.0...100.0
    static let reps = 1.0...30.0
    static let counts = 2...10
    /// The heaviest set of a lift that had no percent, and how far apart the sets start.
    static let topPercent = 85.0
    static let step = 10.0

    /// The lifter's max, when there is one.
    var maxLb: Double?
    /// The weight the lifter's next workout opens at.
    var nextLb: Double?
    var gym: GymInput

    /// The slot with a weight for each set, climbing to the weight it has now.
    func started(_ slot: Prescription) -> Prescription {
        guard !slot.isSetBySet, let reps = slot.reps else { return slot }
        let count = slot.sets >= Self.counts.lowerBound ? slot.sets : 3
        let top = slot.target.percent?.pct ?? Self.topPercent
        var next = slot
        next.bySet = (1...count).map { number in
            SetDose(reps: reps, pct: max(Self.percents.lowerBound, top - Self.step * Double(count - number)))
        }
        next.rpe = nil
        guard case .load(let lb) = slot.target else {
            next.target = .percentOfE1RM(top, maxLb: slot.target.percent?.maxLb ?? maxLb)
            return next.ledByHeaviest()
        }
        return weighed(next, topLb: lb)
    }

    /// The same sets with their weights from the lifter's max, or typed.
    func weighed(_ slot: Prescription, byPercent: Bool) -> Prescription {
        guard byPercent != (slot.target.percent != nil) else { return slot }
        guard byPercent else {
            let top = slot.target.percent
            let lb = top.flatMap { top in top.maxLb.map { $0 * top.pct / 100 } } ?? nextLb ?? WeightUnit.current.bars[0]
            return weighed(slot, topLb: Loads.snap(lb, loadingType: loadingType(slot), gym: own(slot), mode: .down))
        }
        // Without a max the heaviest set starts where a lift done set by set does.
        let topLb = slot.target.loadLb ?? 0
        let ofLb = maxLb.map { max($0, topLb) } ?? topLb * 100 / Self.topPercent
        var next = slot
        for index in next.bySet.indices {
            let pct = ofLb > 0 ? ((next.bySet[index].loadLb ?? 0) / ofLb * 100).rounded() : Self.topPercent
            next.bySet[index].pct = min(max(pct, Self.percents.lowerBound), Self.percents.upperBound)
            next.bySet[index].loadLb = nil
        }
        next.target = .percentOfE1RM(Self.topPercent, maxLb: maxLb)
        return next.ledByHeaviest()
    }

    /// The sets in pounds, the heaviest at `topLb`, from their percents.
    private func weighed(_ slot: Prescription, topLb: Double) -> Prescription {
        let top = slot.bySet.compactMap(\.pct).max() ?? 100
        var next = slot
        for index in next.bySet.indices {
            let share = (next.bySet[index].pct ?? top) / top
            next.bySet[index].loadLb =
                share == 1 ? topLb : Loads.snap(topLb * share, loadingType: loadingType(slot), gym: own(slot))
            next.bySet[index].pct = nil
        }
        next.target = .load(lb: topLb)
        return next.ledByHeaviest()
    }

    /// The gym as the slot's lift meets it.
    private func own(_ slot: Prescription) -> GymInput { gym.forLift(Catalog.exercise(slot.exerciseID)) }

    private func loadingType(_ slot: Prescription) -> LoadingType {
        Catalog.exercise(slot.exerciseID)?.loadingType ?? .barbell
    }

    /// What a set comes to: its percent of the max, rounded to the gym. Nil with no max, or on a typed weight.
    func weight(of dose: SetDose, in slot: Prescription) -> String? {
        guard let pct = dose.pct, let maxLb = slot.target.percent?.maxLb,
            let exercise = Catalog.exercise(slot.exerciseID)
        else { return nil }
        return loadLabel(ProgramSpec.load(pct: pct, maxLb: maxLb, exercise: exercise, gym: gym))
    }
}
