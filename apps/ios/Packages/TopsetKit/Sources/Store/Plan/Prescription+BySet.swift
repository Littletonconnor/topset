import Contracts
import Training

extension Prescription {
    /// Every working set at the count the lift has now, which a lighter week or a
    /// short day changes; empty when all of them are the same.
    var doses: [BySet.Dose] {
        guard isSetBySet else { return [] }
        return BySet.resized(bySet.map(\.dose), to: sets)
    }

    /// The slot at another count of sets, for the program to keep: the lightest go
    /// first, one added repeats the last, and a single set is a lift like any other.
    func withSets(_ count: Int) -> Prescription {
        var slot = self
        slot.sets = count
        if isSetBySet { slot.bySet = count > 1 ? slot.doses.map(SetDose.init) : [] }
        return slot
    }
}

extension SetDose {
    var dose: BySet.Dose {
        BySet.Dose(reps: Bounds(min: reps.min, max: reps.max), pct: pct, loadLb: loadLb)
    }

    init(_ dose: BySet.Dose) {
        self.init(reps: WireRange(min: dose.reps.min, max: dose.reps.max), pct: dose.pct, loadLb: dose.loadLb)
    }
}
