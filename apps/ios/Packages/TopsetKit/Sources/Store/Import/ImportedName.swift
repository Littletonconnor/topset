/// A name in a lifter's file that Topset wasn't sure of, and the exercise its
/// sets went in as: "DB Incline Press" as Incline Dumbbell Press. The lifter
/// can put them on another one afterwards, under Names to check.
public struct ImportedName: Codable, Sendable, Hashable, Identifiable {
    /// The name as the file wrote it.
    public let name: String
    /// The exercise its sets are logged under now.
    public internal(set) var exerciseID: String
    /// Nothing was close, so it became an exercise of the lifter's own.
    public internal(set) var isOwn: Bool
    /// Sets logged under the name, so the biggest question comes first.
    public internal(set) var sets: Int
    /// The `WorkoutExercise` rows it was imported as.
    var entries: [String]

    public var id: String { name }
}
