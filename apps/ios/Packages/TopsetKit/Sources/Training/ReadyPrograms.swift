/// The ready-made programs, written by hand in packages/catalog/programs.json:
/// one version for each number of days, a reason on every lift, and what to do
/// instead when a gym or a limit rules a lift out.
public struct ReadyPrograms: Codable, Hashable, Sendable {
    public struct Lift: Codable, Hashable, Sendable {
        /// A catalog exercise id.
        public var exercise: String
        public var sets: Int
        public var reps: Bounds
        /// Seconds between sets.
        public var rest: Int

        public init(exercise: String, sets: Int, reps: Bounds, rest: Int) {
            self.exercise = exercise
            self.sets = sets
            self.reps = reps
            self.rest = rest
        }
    }

    public struct Day: Codable, Hashable, Sendable {
        public var name: String
        public var lifts: [Lift]

        public init(name: String, lifts: [Lift]) {
            self.name = name
            self.lifts = lifts
        }
    }

    public struct Version: Codable, Hashable, Sendable {
        public var days: [Day]
        /// What this many days leaves for later, when a muscle has no lift of its own.
        public var later: Reason?
    }

    /// "Every muscle at least twice a week", and why that matters.
    public struct Reason: Codable, Hashable, Sendable {
        public var title: String
        public var text: String

        public init(title: String, text: String) {
            self.title = title
            self.text = text
        }
    }

    public struct Program: Codable, Hashable, Sendable, Identifiable {
        public var id: String
        public var name: String
        public var goal: Goal
        public var shelf: Shelf
        /// The exercise whose drawing stands for it.
        public var picture: String
        public var summary: String
        /// The equipment it is written for, as a gym lists it; nil for one that fits itself to the lifter's gym.
        public var kit: [String]?
        /// The days it has to fall on: "sat", "sun".
        public var weekdays: [String]?
        public var reasons: [Reason]
        /// One for each number of days, fewest first.
        public var versions: [Version]

        /// The version for this many days: the most days that still fit, else its shortest week.
        public func version(days: Int) -> Version {
            versions.last { $0.days.count <= days } ?? versions.first ?? Version(days: [])
        }

        /// Whether it uses every kind of weight in `owned` and asks for nothing more: Just Bands for a lifter
        /// with only bands. A home with more gets a program swapped to use all of it.
        func isWritten(for owned: Set<String>) -> Bool {
            guard shelf == .atHome, let kit, owned.isSuperset(of: kit) else { return false }
            return owned.intersection(ReadyPrograms.weights).isSubset(of: kit)
        }
    }

    /// Where the library lists a program.
    public enum Shelf: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
        case allOver = "all_over"
        case stronger
        case oneArea = "one_area"
        case short
        case atHome = "at_home"

        public var id: String { rawValue }
    }

    /// What a lift is there for, and what takes its place, best first.
    public struct Words: Codable, Hashable, Sendable {
        public var why: String
        public var swaps: [String]
    }

    /// The first question: what the lifter wants most.
    public enum Want: String, CaseIterable, Hashable, Sendable, Identifiable {
        case muscle, strength, glutes, upper
        case lessTime = "less_time"

        public var id: String { rawValue }

        /// The program that answers it.
        var programID: String {
            switch self {
            case .muscle: "muscle-all-over"
            case .strength: "stronger-big-lifts"
            case .glutes: "glutes-and-legs-first"
            case .upper: "bigger-upper-body"
            case .lessTime: ReadyPrograms.twoDays
            }
        }
    }

    /// Everything that loads a lift.
    static let weights: Set<String> = [
        "barbell", "dumbbell", "kettlebell", "band", "cable", "machine", "plate_loaded_machine", "smith_machine",
    ]
    static let twoDays = "two-days-a-week"
    static let first = "first-full-body"

    public var programs: [Program]
    /// By exercise id.
    public var lifts: [String: Words]

    public init(programs: [Program], lifts: [String: Words]) {
        self.programs = programs
        self.lifts = lifts
    }

    public func program(_ id: String) -> Program? { programs.first { $0.id == id } }

    /// The one program for these answers. A new lifter starts with First Full
    /// Body whatever they want most; all-over muscle on two days is Two Days a
    /// Week, and at home it is the program written for what the lifter has.
    public func pick(_ want: Want, days: Int, experience: Experience, kit: Set<String>? = nil) -> Program? {
        if experience == .new { return program(Self.first) }
        if want == .muscle, days <= 2 { return program(Self.twoDays) }
        if want == .muscle, let kit, let written = programs.first(where: { $0.isWritten(for: kit) }) { return written }
        return program(want.programID)
    }
}
