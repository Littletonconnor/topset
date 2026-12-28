import Foundation
import Synchronization
import Training
import os

/// The seed catalog of 1,807 exercises, read once from the package's resources,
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

    /// The lifter's rest for an exercise with none of its own, in seconds, from its mechanic.
    public static func defaultRest(_ id: String, _ setting: RestSetting = .current) -> Int {
        exercise(id)?.mechanic == .isolation ? setting.accessory : setting.compound
    }

    /// Reads the catalog and its search words now, on a background task, so
    /// the first search is instant.
    public static func warm() {
        Task.detached(priority: .utility) { _ = searchKeys.count }
    }

    /// Exercises matching a search, best first: an exact name or alias, then
    /// the same lift said another way ("Leg Press (Machine)"), then names that
    /// start with the query, then names with a word starting with each word of
    /// it, then aliases that have, then lifts whose names and equipment have
    /// every word between them. A longer search nothing in the catalog answers
    /// in full gives the lifts that come closest. Ties keep the list's order.
    /// Leave `exercises` out to search the whole catalog; `closest: false` gives only full answers.
    public static func search(
        _ query: String, in exercises: [CatalogExercise]? = nil, closest isClosestToo: Bool = true
    ) -> [CatalogExercise] {
        guard let typed = SearchKey.Query(query) else { return exercises ?? all }
        let meant = SearchWords.Query(query)
        // The whole catalog walks its keys in order; any other list looks each one up by id.
        let rows = exercises.map { $0.map { searchKeys[$0.id] ?? Keys($0) } } ?? orderedKeys
        let list = exercises ?? all
        let found = matches(typed, meant, in: rows)
        if !found.isEmpty { return found.map { list[$0] } }
        // The closest lifts stand in only for a name Topset doesn't know. A lift it does know that this list
        // leaves out, such as one the gym has no equipment for, is not answered with another.
        guard isClosestToo, meant.slack > 0, exercises == nil || matches(typed, meant, in: orderedKeys).isEmpty else {
            return []
        }
        return closest(to: meant, slack: meant.slack, in: rows.indices, of: rows).map { list[$0] }
    }

    /// The rows that answer a search in full, by position, best first.
    private static func matches(_ typed: SearchKey.Query, _ meant: SearchWords.Query, in rows: [Keys]) -> [Int] {
        var exact: [Int] = []
        var named: [Int] = []
        var tiers: [[Int]] = Array(repeating: [], count: SearchKey.tiers)
        var rest: [Int] = []
        for (row, key) in rows.enumerated() {
            let tier = key.typed.tier(for: typed)
            if tier == 0 {
                exact.append(row)
            } else if key.meant.names(meant) {
                named.append(row)
            } else if let tier {
                tiers[tier].append(row)
            } else {
                rest.append(row)
            }
        }
        return exact + named + tiers.joined() + closest(to: meant, slack: 0, in: rest, of: rows)
    }

    /// The rows that lack at most `slack` of the search's words, nearest first.
    private static func closest(
        to query: SearchWords.Query, slack: Int, in positions: some Sequence<Int>, of rows: [Keys]
    ) -> [Int] {
        // In steps, each with its type: as one chain the compiler gives up on it.
        var near: [(distance: SearchWords.Distance, row: Int)] = []
        for row in positions {
            guard let distance = rows[row].meant.distance(to: query, slack: slack) else { continue }
            near.append((distance, row))
        }
        near.sort { $0.distance == $1.distance ? $0.row < $1.row : $0.distance < $1.distance }
        return near.map(\.row)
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
                guard let tier = orderedKeys[row].typed.tier(for: query) else { continue }
                guard index < wanted.count - 1 || tier < best?.tier ?? SearchKey.tiers else { continue }
                // Queries after one that has matched can't win, so the rest of the pass skips them.
                best = (row, tier)
                wanted.removeSubrange((index + 1)...)
                break
            }
        }
        return best.map { all[$0.row] }
    }

    /// An exercise's words as typed, and as every app's spelling comes down to.
    private struct Keys: Sendable {
        let typed: SearchKey
        let meant: SearchWords

        init(_ exercise: CatalogExercise) {
            typed = SearchKey(exercise)
            meant = SearchWords(exercise)
        }
    }

    /// Each catalog exercise's words, split once so a keystroke only compares,
    /// in the catalog's order: a search walks them without hashing 1,807 ids.
    private static let orderedKeys: [Keys] = all.map(Keys.init)

    /// The first letters in each key, on their own: most rows are ruled out
    /// by these alone, without reading the key.
    private static let orderedInitials: [UInt64] = orderedKeys.map(\.typed.initials)

    /// The same keys by id, for searching a list other than the whole catalog.
    private static let searchKeys: [String: Keys] = Dictionary(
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
