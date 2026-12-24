import Foundation
import Synchronization
import Training
import os

/// The seed catalog of 1,752 exercises, read once from the package's resources,
/// and the lifter's own exercises, registered as they load or are made.
///
/// The first read decodes about 1 MB of JSON, a few milliseconds, so the app
/// warms it off the main thread at launch (`Catalog.warm()`); after that every
/// lookup is a dictionary read.
public enum Catalog {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "catalog")

    /// Every exercise, in catalog order.
    public static let all: [CatalogExercise] = load()

    /// What a workout or a program day can hold: everything but cardio, which is tracked on its own.
    public static let lifts: [CatalogExercise] = all.filter(\.isLift)

    private static let byID: [String: CatalogExercise] = Dictionary(
        all.map { ($0.id, $0) },
        uniquingKeysWith: { first, _ in first }
    )

    /// The lifter's exercises by id. Written on the main actor, read anywhere.
    private static let custom = Mutex<[String: CatalogExercise]>([:])

    public static func exercise(_ id: String) -> CatalogExercise? {
        byID[id] ?? custom.withLock { $0[id] }
    }

    /// The lifter's own exercises, by name.
    public static var customExercises: [CatalogExercise] {
        custom.withLock { Array($0.values) }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Makes custom exercises findable by id everywhere the catalog is read.
    public static func register(_ exercises: [CatalogExercise]) {
        custom.withLock { known in
            for exercise in exercises { known[exercise.id] = exercise }
        }
    }

    /// Forgets custom exercises that were deleted.
    public static func unregister(_ ids: Set<String>) {
        custom.withLock { known in
            for id in ids { known[id] = nil }
        }
    }

    /// The name to show for an exercise id, even one the catalog lacks.
    public static func name(_ id: String) -> String {
        exercise(id)?.name ?? id
    }

    /// Heavy compound work: a rep target that tops out at this many reps or fewer.
    public static let heavyReps = 6.0
    /// Heavy compound work rests at least this long, in seconds.
    public static let heavyRestSeconds = 180

    /// Default rest in seconds for an exercise, from its mechanic and rep
    /// target: heavy compound work rests at least `heavyRestSeconds`.
    public static func defaultRest(_ id: String, reps: Double? = nil, compound: Int = 150, isolation: Int = 90) -> Int {
        if exercise(id)?.mechanic == .isolation { return isolation }
        return (reps ?? .infinity) <= heavyReps ? max(compound, heavyRestSeconds) : compound
    }

    /// Reads the catalog and its search words now, on a background task, so
    /// the first search is instant.
    public static func warm() {
        Task.detached(priority: .utility) { _ = searchKeys.count }
    }

    /// Exercises matching a search, best first: an exact name or alias, then
    /// names that start with the query, then names with a word starting with
    /// each word of it, then aliases that have. Ties keep the list's order.
    /// Leave `exercises` out to search the whole catalog.
    public static func search(_ query: String, in exercises: [CatalogExercise]? = nil) -> [CatalogExercise] {
        guard let wanted = SearchKey.Query(query) else { return exercises ?? all }
        var tiers: [[CatalogExercise]] = Array(repeating: [], count: SearchKey.tiers)
        // The whole catalog walks its keys in order; any other list looks each one up by id.
        if let exercises {
            for exercise in exercises {
                if let tier = (searchKeys[exercise.id] ?? SearchKey(exercise)).tier(for: wanted) {
                    tiers[tier].append(exercise)
                }
            }
        } else {
            for (exercise, key) in zip(all, orderedKeys) {
                if let tier = key.tier(for: wanted) { tiers[tier].append(exercise) }
            }
        }
        return Array(tiers.joined())
    }

    /// True when a search among lifts found nothing because what it names is cardio: "treadmill", "spin".
    public static func namesCardio(_ query: String) -> Bool {
        SearchKey.Query(query) != nil && search(query).contains { !$0.isLift }
    }

    /// The first result `search` gives for the earliest query that finds
    /// anything, in one pass over the catalog: several queries for less than
    /// the cost of one search each.
    public static func bestMatch(forFirstOf queries: [String]) -> CatalogExercise? {
        var wanted = queries.compactMap(SearchKey.Query.init)
        var best: (row: Int, tier: Int)?
        // Rows are kept by position: copying an exercise for each one costs more than comparing its words.
        for (row, initials) in orderedInitials.enumerated() {
            for (index, query) in wanted.enumerated() where query.initials & ~initials == 0 {
                guard let tier = orderedKeys[row].tier(for: query) else { continue }
                guard index < wanted.count - 1 || tier < best?.tier ?? SearchKey.tiers else { continue }
                // Queries after one that has matched can't win, so the rest of the pass skips them.
                best = (row, tier)
                wanted.removeSubrange((index + 1)...)
                break
            }
        }
        return best.map { all[$0.row] }
    }

    /// Each catalog exercise's words, split once so a keystroke only compares,
    /// in the catalog's order: a search walks them without hashing 1,752 ids.
    private static let orderedKeys: [SearchKey] = all.map(SearchKey.init)

    /// The first letters in each key, on their own: most rows are ruled out
    /// by these alone, without reading the key.
    private static let orderedInitials: [UInt64] = orderedKeys.map(\.initials)

    /// The same keys by id, for searching a list other than the whole catalog.
    private static let searchKeys: [String: SearchKey] = Dictionary(
        zip(all.map(\.id), orderedKeys).map { ($0, $1) },
        uniquingKeysWith: { first, _ in first }
    )

    private struct File: Decodable {
        let exercises: [CatalogExercise]
    }

    private static func load() -> [CatalogExercise] {
        guard let url = Bundle.module.url(forResource: "exercises", withExtension: "json") else {
            log.fault("exercises.json is missing from the Store bundle")
            return []
        }
        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try decoder.decode(File.self, from: Data(contentsOf: url)).exercises
        } catch {
            log.fault("exercises.json did not decode: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "catalog.decode")
            return []
        }
    }
}
