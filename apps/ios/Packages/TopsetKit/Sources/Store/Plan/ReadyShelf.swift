import Training

/// One shelf of the ready-made library: its name and the programs on it this lifter could do.
public struct ReadyShelf: Identifiable, Hashable, Sendable {
    public let shelf: ReadyPrograms.Shelf
    public let programs: [ReadyPrograms.Program]

    public var id: ReadyPrograms.Shelf { shelf }

    /// Every shelf with something on it. At home the programs written for home come first.
    public static func all(for input: ReadyProgram.Input) -> [ReadyShelf] {
        let shelves = ReadyPrograms.Shelf.allCases
        let isHome = input.kit.isDisjoint(with: ["cable", "machine"])
        let order = isHome ? [.atHome] + shelves.filter { $0 != .atHome } : shelves
        return order.map { shelf in
            ReadyShelf(
                shelf: shelf,
                programs: ReadyProgram.all.filter {
                    $0.shelf == shelf && ReadyProgram.library.suits($0, lifter: input.using($0).lifter)
                })
        }
        .filter { !$0.programs.isEmpty }
    }
}
