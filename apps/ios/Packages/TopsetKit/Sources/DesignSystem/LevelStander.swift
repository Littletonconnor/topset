/// Someone standing on a level: 0 is the lowest.
public struct LevelStander: Identifiable, Equatable, Sendable {
    public let id: String
    public let level: Int

    public init(id: String, level: Int) {
        self.id = id
        self.level = level
    }
}
