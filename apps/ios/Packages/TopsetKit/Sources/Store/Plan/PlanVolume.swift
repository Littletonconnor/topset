import Contracts
import Training

/// Hard sets per muscle group in one ordinary week of a plan: primary muscles
/// count a whole set, secondary ones half, as the training summary counts.
public enum PlanVolume {
    public struct Row: Hashable, Sendable, Identifiable {
        public let group: MuscleGroup
        public let sets: Double
        public var id: MuscleGroup { group }
    }

    /// Groups with any sets, in the summary's order.
    /// - Parameter exercise: the catalog entry for an exercise id, nil if unknown.
    public static func weekly(_ days: [ProgramDay], exercise: (String) -> ExerciseInput?) -> [Row] {
        var totals: [MuscleGroup: Double] = [:]
        for prescription in days.flatMap(\.prescriptions) {
            guard let input = exercise(prescription.exerciseID) else { continue }
            for (group, credit) in MuscleCredits(input).groups {
                totals[group, default: 0] += credit * Double(prescription.sets)
            }
        }
        return MuscleGroup.allCases.compactMap { group in
            totals[group].map { Row(group: group, sets: $0) }
        }
    }

    /// The range of weekly hard sets most lifters grow on, for the grey band.
    public static let suggested: ClosedRange<Double> = 10...20
}
