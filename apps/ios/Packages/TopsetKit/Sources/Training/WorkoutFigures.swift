/// The numbers on a finished workout: what the summary and History show.
public struct WorkoutFigures: Hashable, Sendable {
    public var durationSeconds: Int
    public var tonnageLb: Double
    /// Logged sets that are not warm-ups.
    public var workingSets: Int

    public init(durationSeconds: Int, tonnageLb: Double, workingSets: Int) {
        self.durationSeconds = durationSeconds
        self.tonnageLb = tonnageLb
        self.workingSets = workingSets
    }

    /// One exercise's logged sets and what the math needs to know about it.
    public struct Exercise: Sendable {
        public var traits: ExerciseTraits
        public var sets: [SetInput]

        public init(traits: ExerciseTraits, sets: [SetInput]) {
            self.traits = traits
            self.sets = sets
        }
    }

    public static func make(durationSeconds: Int, exercises: [Exercise], bodyweightLb: Double? = nil) -> Self {
        var tonnage = 0.0
        var working = 0
        for exercise in exercises {
            for set in exercise.sets {
                tonnage += SetMath.tonnage(set, exercise.traits, bodyweightLb: bodyweightLb)
                if set.type != .warmup && !set.type.isPart { working += 1 }
            }
        }
        return WorkoutFigures(durationSeconds: durationSeconds, tonnageLb: tonnage, workingSets: working)
    }
}

/// How figures read: "58:12", "21.6k", "1:42".
public enum FigureText {
    /// Minutes and seconds under an hour, else hours and minutes: "58:12", "1:04:09".
    public static func duration(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let hours = clamped / 3600
        let minutes = (clamped % 3600) / 60
        let rest = clamped % 60
        let mm = minutes < 10 && hours > 0 ? "0\(minutes)" : "\(minutes)"
        let ss = rest < 10 ? "0\(rest)" : "\(rest)"
        return hours > 0 ? "\(hours):\(mm):\(ss)" : "\(mm):\(ss)"
    }
}
