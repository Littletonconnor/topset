// Which shelf a program sits on, and who it is for.

extension ReadyPrograms {
    /// Where the library lists a program.
    public enum Shelf: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
        case allOver = "all_over"
        case stronger
        case oneArea = "one_area"
        case sport
        case short
        case atHome = "at_home"

        public var id: String { rawValue }
    }

    /// Everything that loads a lift.
    static let weights: Set<String> = [
        "barbell", "dumbbell", "kettlebell", "band", "cable", "machine", "plate_loaded_machine", "smith_machine",
    ]

    /// Whether a program leaves the lifter a real workout on each day. One split into a back day and a chest
    /// day has nothing for the back in a gym with nothing to pull on.
    public func suits(_ program: Program, lifter: Lifter) -> Bool {
        program.version(days: 0).days.allSatisfy { swapped($0, for: lifter).lifts.count >= Self.dayLifts }
    }
}

extension ReadyPrograms.Program {
    /// Whether it uses every kind of weight in `owned` and asks for nothing more: Just Bands for a lifter
    /// with only bands. A home with more gets a program swapped to use all of it.
    func isWritten(for owned: Set<String>) -> Bool {
        guard shelf == .atHome, let kit, owned.isSuperset(of: kit) else { return false }
        return owned.intersection(ReadyPrograms.weights).isSubset(of: kit)
    }
}
