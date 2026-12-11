import Foundation
import os

/// The 332-exercise seed catalog, read once from the package's resources.
///
/// The first read decodes about 190 KB of JSON, a few milliseconds, so the app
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

    public static func exercise(_ id: String) -> CatalogExercise? {
        byID[id]
    }

    /// Reads the catalog now, on a background task, so the first search is instant.
    public static func warm() {
        Task.detached(priority: .utility) { _ = all.count }
    }

    /// Exercises matching a search, best first: names that start with the
    /// query, then names or aliases that contain every word of it.
    public static func search(_ query: String, in exercises: [CatalogExercise] = all) -> [CatalogExercise] {
        let words = query.lowercased().split(separator: " ").map(String.init)
        guard !words.isEmpty else { return exercises }
        let joined = words.joined(separator: " ")
        var starts: [CatalogExercise] = []
        var contains: [CatalogExercise] = []
        for exercise in exercises {
            let name = exercise.name.lowercased()
            if name.hasPrefix(joined) || exercise.aliases.contains(where: { $0.hasPrefix(joined) }) {
                starts.append(exercise)
            } else if words.allSatisfy({ matches($0, name: name, aliases: exercise.aliases) }) {
                contains.append(exercise)
            }
        }
        return starts + contains
    }

    private static func matches(_ word: String, name: String, aliases: [String]) -> Bool {
        name.contains(word) || aliases.contains { $0.contains(word) }
    }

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
            return []
        }
    }
}
