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

    /// Every group in the summary's order, a group the plan leaves out at 0,
    /// so a muscle the week misses shows as missed rather than not at all.
    /// Empty while the plan has no sets, so an empty week draws nothing.
    public static func everyGroup(_ rows: [Row]) -> [Row] {
        guard rows.contains(where: { $0.sets > 0 }) else { return [] }
        let sets = Dictionary(rows.map { ($0.group, $0.sets) }, uniquingKeysWith: +)
        return MuscleGroup.allCases.map { Row(group: $0, sets: sets[$0] ?? 0) }
    }

    /// The weekly hard sets most lifters grow on for a group, for the grey
    /// band: the same bands the lifter's AI reads in the training summary.
    public static func range(for group: MuscleGroup) -> ClosedRange<Double> {
        guard let bounds = PeriodVolume.groupTargets[group] else { return fallback }
        return bounds.min...bounds.max
    }

    /// Every group's band at once, "0 to 52": the lowest floor to the highest ceiling.
    public static var span: String {
        let bands = PeriodVolume.groupTargets.values
        let low = bands.map(\.min).min() ?? fallback.lowerBound
        let high = bands.map(\.max).max() ?? fallback.upperBound
        return "\(Int(low)) to \(Int(high))"
    }

    /// For a group with no band of its own, which the summary never has.
    private static let fallback: ClosedRange<Double> = 10...14
}
