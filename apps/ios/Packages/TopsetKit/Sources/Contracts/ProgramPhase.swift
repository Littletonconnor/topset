/// Where a program sits among its phases: "phase 2 of 3". Each phase is a
/// program of its own, and the first one's id joins them.
/// `ProgramPhase` in packages/schema/src/programPhase.ts.
public struct ProgramPhase: Codable, Hashable, Sendable {
    /// The first phase's program id, the same on every phase.
    public var seriesID: String
    /// 1 for the first.
    public var number: Int
    public var of: Int
    /// "Heavier".
    public var name: String

    public init(seriesID: String, number: Int, of: Int, name: String) {
        self.seriesID = seriesID
        self.number = number
        self.of = of
        self.name = name
    }

    enum CodingKeys: String, CodingKey {
        case number, of, name
        case seriesID = "series_id"
    }
}
