// Weekly volume: hard sets per muscle, group and exercise, and tonnage.
// Ported from packages/training/src/volume.ts.

/// One calendar week's volume.
public struct WeekVolume: Codable, Hashable, Sendable {
    public struct ExerciseTotals: Codable, Hashable, Sendable {
        public var hardSets: Double
        public var tonnageLb: Double
    }

    /// Monday of the calendar week.
    public var weekOf: String
    public var sessions: Int
    /// Keyed by `Muscle` raw value.
    public var byMuscle: [String: Double]
    /// Keyed by `MuscleGroup` raw value.
    public var byGroup: [String: Double]
    public var byExercise: [String: ExerciseTotals]
    public var tonnageLb: Double
    /// Logged exercise ids missing from the catalog, in first-seen order.
    public var unknownExercises: [String]

    init(weekOf: String) {
        self.weekOf = weekOf
        sessions = 0
        byMuscle = [:]
        byGroup = [:]
        byExercise = [:]
        tonnageLb = 0
        unknownExercises = []
    }

    mutating func add(_ entry: SessionExerciseInput, _ exercise: ExerciseInput, bodyweightLb: Double?) {
        var hardSets = 0.0
        var tonnage = 0.0
        // Cardio is a day trained, never a hard set.
        let lifts = !CardioExercises.isCardio(entry.exerciseId)
        for set in entry.sets {
            if lifts { hardSets += SetMath.hardSetCredit(set) }
            tonnage += SetMath.tonnage(set, exercise.traits, bodyweightLb: bodyweightLb)
        }
        if hardSets > 0 {
            let credits = MuscleCredits(exercise)
            for (muscle, credit) in credits.muscles {
                byMuscle[muscle.rawValue, default: 0] += hardSets * credit
            }
            for (group, credit) in credits.groups {
                byGroup[group.rawValue, default: 0] += hardSets * credit
            }
        }
        let rounded = roundHalfUp(tonnage)
        byExercise[entry.exerciseId, default: ExerciseTotals(hardSets: 0, tonnageLb: 0)].hardSets += hardSets
        byExercise[entry.exerciseId, default: ExerciseTotals(hardSets: 0, tonnageLb: 0)].tonnageLb += rounded
        tonnageLb += rounded
    }
}

public enum Volume {
    /// Hard sets per muscle, group and exercise for each calendar week (Monday
    /// start). Discarded and in-progress sessions are left out. Oldest week first.
    public static func weekly(_ sessions: [SessionInput], catalog: ExerciseCatalog) -> [WeekVolume] {
        var weeks: [String: WeekVolume] = [:]
        for session in sessions where session.isCounted {
            let weekOf = LocalDay.weekStart(session.localDate)
            var week = weeks[weekOf] ?? WeekVolume(weekOf: weekOf)
            week.sessions += 1
            for entry in session.exercises {
                if let exercise = catalog[entry.exerciseId] {
                    week.add(entry, exercise, bodyweightLb: session.bodyweightLb)
                } else if !week.unknownExercises.contains(entry.exerciseId) {
                    week.unknownExercises.append(entry.exerciseId)
                }
            }
            weeks[weekOf] = week
        }
        return weeks.values.sorted { $0.weekOf < $1.weekOf }
    }
}
