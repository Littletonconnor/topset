// Part of a program version's plan, as packages/schema/src/program.ts describes it.

/// A lighter week: fewer sets and less load in the listed weeks.
public struct PlanDeload: Codable, Hashable, Sendable {
    public var weeks: [Int]
    public var setsDelta: Int
    public var loadPct: Int

    public init(weeks: [Int], setsDelta: Int = -1, loadPct: Int = -10) {
        self.weeks = weeks
        self.setsDelta = setsDelta
        self.loadPct = loadPct
    }

    enum CodingKeys: String, CodingKey {
        case weeks
        case setsDelta = "sets_delta"
        case loadPct = "load_pct"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        weeks = try container.decode([Int].self, forKey: .weeks)
        setsDelta = try container.decodeIfPresent(Int.self, forKey: .setsDelta) ?? -1
        loadPct = try container.decodeIfPresent(Int.self, forKey: .loadPct) ?? -10
    }
}
