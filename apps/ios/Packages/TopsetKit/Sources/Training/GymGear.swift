// Ported from packages/training/src/gymGear.ts. Fixtures: gym-gear.json.

/// What a gym really has. `packages/catalog/equipment.json` lists every piece
/// of equipment a lifter can own; this reads a gym's saved list against it
/// and says what an exercise needs that the gym lacks.
public enum GymGear {
    /// One line of equipment.json.
    public struct Item: Decodable, Hashable, Identifiable, Sendable {
        public let id: String
        public let name: String
        /// Other names lifters know it by, for search: "Hex bar".
        public let also: [String]
        /// One of the ten things the first gym screen asked about.
        public let asked: Bool
        /// The first gym screen's answer that covered this: a rope came with the cables.
        public let with: String?
        /// Not in most gyms, so fewer than all ten answers never stand for it.
        public let rare: Bool
        /// Assumed in a home gym too.
        public let home: Bool

        private enum CodingKeys: CodingKey {
            case id, name, also, asked, with, rare, home
        }

        /// The file leaves out what doesn't apply.
        public init(from decoder: any Decoder) throws {
            let row = try decoder.container(keyedBy: CodingKeys.self)
            id = try row.decode(String.self, forKey: .id)
            name = try row.decode(String.self, forKey: .name)
            also = try row.decodeIfPresent([String].self, forKey: .also) ?? []
            asked = try row.decodeIfPresent(Bool.self, forKey: .asked) ?? false
            with = try row.decodeIfPresent(String.self, forKey: .with)
            rare = try row.decodeIfPresent(Bool.self, forKey: .rare) ?? false
            home = try row.decodeIfPresent(Bool.self, forKey: .home) ?? false
        }
    }

    /// In a saved list, says the lifter picked it from the full equipment list, so it stands as it is.
    public static let picked = "bodyweight"

    /// "Some machine": an exercise that also names the machine needs only that one.
    private static let anyMachine: Set<String> = ["machine", "plate_loaded_machine", "cardio_machine"]

    /// Stations with a cable of their own, so a home pulldown tower needs no cable machine.
    private static let cableStations: Set<String> = ["lat_pulldown", "seated_row_station"]

    /// The gym's equipment in full. All ten first answers on is how every gym
    /// starts, and means everything on the list until the lifter turns
    /// something off. With fewer, each answer stands for what goes with it,
    /// more in a gym with cables or machines than at home. A list picked from
    /// the full one stands.
    public static func full(_ saved: [String], items: [Item]) -> Set<String> {
        let has = Set(saved)
        guard !has.contains(picked) else { return has }
        if isEverything(has, items: items) { return has.union(items.map(\.id)).union([picked]) }
        return has.union(items.filter { isCovered($0, by: has) }.map(\.id)).union([picked])
    }

    /// Whether a saved list is the one every gym starts with: all ten first answers, nothing picked yet.
    public static func isEverything(_ saved: Set<String>, items: [Item]) -> Bool {
        !saved.contains(picked) && items.allSatisfy { !$0.asked || saved.contains($0.id) }
    }

    /// Whether the first gym screen's answers stood for this item too.
    private static func isCovered(_ item: Item, by answers: Set<String>) -> Bool {
        guard !item.asked, !item.rare else { return false }
        let commercial = answers.contains("cable") || answers.contains("machine")
        return (item.with.map(answers.contains) ?? true) && (commercial || item.home)
    }

    /// What an exercise needs that the gym lacks: ["rope_attachment"].
    public static func missing(_ needs: [String], owned: Set<String>) -> [String] {
        let named = needs.contains { $0 != picked && !anyMachine.contains($0) }
        let ownCable = needs.contains(where: cableStations.contains)
        return needs.filter { need in
            need != picked && !owned.contains(need) && !(named && anyMachine.contains(need))
                && !(ownCable && need == "cable")
        }
    }

    /// A list picked from the full one after some of the ten first answers
    /// changed: an answer turned off takes what goes with it, one turned on
    /// brings all of it back, and everything else stays as the lifter picked it.
    public static func changing(
        _ gear: Set<String>, adding: Set<String>, removing: Set<String>, items: [Item]
    ) -> Set<String> {
        let gone = items.filter { $0.with.map(removing.contains) ?? false }.map(\.id)
        let kept = gear.subtracting(removing).subtracting(gone).union(adding)
        let brought = items.filter { $0.with.map(adding.contains) ?? false }.map(\.id)
        return kept.union(brought)
    }
}
