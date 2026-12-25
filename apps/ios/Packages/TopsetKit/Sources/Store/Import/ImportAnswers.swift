import Foundation
import HistoryFiles

/// The lifter's answers to "Which exercise is this?", kept per source app so a
/// second file from the same app never asks about the same name again. An
/// answer is a catalog or custom exercise id, or "" for "keep it as my own".
/// Kept in the phone's settings, not the database: answers are a convenience,
/// and losing them only means a name is asked about once more.
public struct ImportAnswers {
    /// The answer meaning "make it one of my own exercises".
    public static let ownExercise = ""

    private let defaults: UserDefaults
    private let source: HistoryFile.Source

    public init(source: HistoryFile.Source, defaults: UserDefaults = .standard) {
        self.source = source
        self.defaults = defaults
    }

    private var key: String { "import.answers.\(source.rawValue)" }

    /// Saved answers by the name as the file wrote it, normalized.
    public var all: [String: String] {
        (defaults.dictionary(forKey: key) as? [String: String]) ?? [:]
    }

    public func answer(for name: String) -> String? {
        all[ExerciseMatch.normalized(name)]
    }

    /// Adds answers to the saved ones; a new answer for a name replaces the old.
    public func save(_ answers: [String: String]) {
        guard !answers.isEmpty else { return }
        var merged = all
        for (name, id) in answers { merged[ExerciseMatch.normalized(name)] = id }
        defaults.set(merged, forKey: key)
    }
}
