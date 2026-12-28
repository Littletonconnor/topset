import Contracts
import Training

extension OpeningLoad {
    /// Each set at today's weight, on a lift whose program gives every set its own;
    /// empty on any other, and while the first workout finds the max.
    var sets: [BySet.Dose] {
        guard let loadLb, !findsMax else { return [] }
        let weights = BySet.Weights(topLb: loadLb, loadingType: kit.loadingType, gym: kit.gym, maxLb: percent?.maxLb)
        return zip(doses, BySet.loads(doses, at: weights)).map { dose, load in
            BySet.Dose(reps: dose.reps, loadLb: load)
        }
    }

    /// The rows of a lift done set by set; nil when every set is the same.
    var rowsBySet: [Prefill.Row]? {
        let sets = sets
        guard !sets.isEmpty else { return nil }
        return sets.map { Prefill.Row(type: .working, loadLb: $0.loadLb, reps: Int($0.reps.min)) }
    }
}
