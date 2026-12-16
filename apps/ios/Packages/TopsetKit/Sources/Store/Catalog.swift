import Foundation
import Synchronization
import Training
import os

/// The seed catalog of 677 exercises, read once from the package's resources,
/// and the lifter's own exercises, registered as they load or are made.
///
/// The first read decodes about 390 KB of JSON, a few milliseconds, so the app
/// warms it off the main thread at launch (`Catalog.warm()`); after that every
/// lookup is a dictionary read.
public enum Catalog {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "catalog")

    /// Every exercise, in catalog order.
    public static let all: [CatalogExercise] = load()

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

    /// Exercises that work the same main muscle, for Swap: same equipment first.
    public static func alternatives(to id: String, limit: Int = 12) -> [CatalogExercise] {
        guard let original = exercise(id), let muscle = original.primaryMuscles.first else { return [] }
        let matches = (all + customExercises).filter { $0.id != id && $0.primaryMuscles.first == muscle }
        let same = matches.filter { $0.loadingType == original.loadingType }
        let other = matches.filter { $0.loadingType != original.loadingType }
        return Array((same + other).prefix(limit))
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

    /// The first result `search` would give for each query, in one pass over
    /// the catalog: several queries for the cost of one search.
    public static func bestMatches(for queries: [String]) -> [CatalogExercise?] {
        let wanted = queries.map(SearchKey.Query.init)
        var best: [(tier: Int, exercise: CatalogExercise)?] = Array(repeating: nil, count: queries.count)
        for (exercise, key) in zip(all, orderedKeys) {
            for (index, query) in wanted.enumerated() {
                guard let query, let tier = key.tier(for: query), tier < best[index]?.tier ?? SearchKey.tiers else {
                    continue
                }
                best[index] = (tier, exercise)
            }
        }
        return best.map { $0?.exercise }
    }

    /// Each catalog exercise's words, split once so a keystroke only compares,
    /// in the catalog's order: a search walks them without hashing 677 ids.
    private static let orderedKeys: [SearchKey] = all.map(SearchKey.init)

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
