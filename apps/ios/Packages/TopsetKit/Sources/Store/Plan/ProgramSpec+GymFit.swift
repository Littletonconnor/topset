import Contracts
import Foundation

/// A friend's program in this lifter's gym.
extension ProgramSpec {
    /// One lift to do in place of another.
    public struct FitSwap: Hashable, Sendable {
        public let slotKey: String
        public let exercise: CatalogExercise
    }

    /// The lifts this lifter's gym can't load or their limits rule out, each with the closest one that works.
    /// A lift with nothing close stays, for the lifter to decide.
    public func swaps(toFit input: ReadyProgram.Input) -> [FitSwap] {
        let fit = SwapFit(equipment: Array(input.kit), removed: input.removed, avoidPatterns: Array(input.avoid))
        return days.flatMap { day -> [FitSwap] in
            var day = day
            return day.prescriptions.indices.compactMap { index -> FitSwap? in
                let slot = day.prescriptions[index]
                guard Catalog.exercise(slot.exerciseID) != nil, !input.canDo(slot.exerciseID) else { return nil }
                let taken = Set(day.prescriptions.map(\.exerciseID))
                let swap =
                    ReadyProgram.swaps(for: slot.exerciseID, in: day, input: input).first
                    ?? Catalog.alternatives(to: slot.exerciseID, fit: fit).first { !taken.contains($0.id) }
                guard let swap else { return nil }
                day.prescriptions[index].exerciseID = swap.id
                return FitSwap(slotKey: slot.slotKey, exercise: swap)
            }
        }
    }
}
