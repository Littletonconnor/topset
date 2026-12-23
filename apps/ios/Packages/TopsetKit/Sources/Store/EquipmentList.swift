import Foundation
import Training
import os

/// Every piece of equipment a gym can have, in the groups the equipment
/// screen shows. Read once from the package's resources
/// (`packages/catalog/equipment.json`).
public enum EquipmentList {
    public struct Section: Decodable, Hashable, Identifiable, Sendable {
        public let title: String
        public let items: [GymGear.Item]

        public var id: String { title }
    }

    private static let log = Logger(subsystem: "app.topset.Topset", category: "equipment")

    public static let sections: [Section] = load()
    static let items: [GymGear.Item] = sections.flatMap(\.items)
    /// How many pieces the list has, for "96 of 145".
    public static let count = items.count
    private static let ids = Set(items.map(\.id))
    /// The words of each group's title and of each item's names, split once.
    private static let titles = sections.map { SearchKey.words($0.title) }
    private static let names = Dictionary(
        items.map { ($0.id, ([$0.name] + $0.also).map(SearchKey.words)) },
        uniquingKeysWith: { first, _ in first }
    )

    /// How many pieces of the list a gym has.
    public static func owned(in kit: Set<String>) -> Int {
        kit.intersection(ids).count
    }

    /// The groups with only the items whose name, other names or group match
    /// every word of the query: "hex" finds the trap bar, "cardio" every
    /// cardio machine. The whole list for an empty query.
    public static func search(_ query: String) -> [Section] {
        let wanted = SearchKey.words(query).map(SearchKey.stem)
        guard !wanted.isEmpty else { return sections }
        return zip(sections, titles).compactMap { section, title in
            if SearchKey.covers(title, wanted) { return section }
            let items = section.items.filter { item in
                names[item.id, default: []].contains { SearchKey.covers($0, wanted) }
            }
            return items.isEmpty ? nil : Section(title: section.title, items: items)
        }
    }

    private struct File: Decodable {
        let sections: [Section]
    }

    private static func load() -> [Section] {
        guard let url = Bundle.module.url(forResource: "equipment", withExtension: "json") else {
            log.fault("equipment.json is missing from the Store bundle")
            return []
        }
        do {
            return try JSONDecoder().decode(File.self, from: Data(contentsOf: url)).sections
        } catch {
            log.fault("equipment.json did not decode: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "equipment.decode")
            return []
        }
    }
}
