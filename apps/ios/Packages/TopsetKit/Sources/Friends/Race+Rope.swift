/// A tug of war's two ends: the lifter's and the other. With several friends
/// each end pulls with the average of its people, so a side of three is no
/// stronger than a side of two.
struct RaceRope: Equatable {
    struct End: Equatable {
        /// Everyone on it, the lifter first on theirs.
        let sides: [Race.Side]
        /// How much of their own plans they have done between them, 0 to 1.
        var share: Double { sides.isEmpty ? 0 : sides.reduce(0) { $0 + $1.share } / Double(sides.count) }
    }

    let mine: End
    let theirs: End

    /// - Parameter sides: the lifter first. Until the server has split them they go
    ///   to one end and the other in turn, as it will.
    init(_ sides: [Race.Side]) {
        guard sides.count > 2 else {
            mine = End(sides: Array(sides.prefix(1)))
            theirs = End(sides: Array(sides.dropFirst()))
            return
        }
        let ends = sides.enumerated().map { place, side in (side: side, end: side.team ?? place % 2) }
        let own = ends.first { $0.side.me }?.end ?? 0
        mine = End(sides: ends.filter { $0.end == own }.map(\.side))
        theirs = End(sides: ends.filter { $0.end != own }.map(\.side))
    }

    /// Where the rope is, from -1 for all the way to the lifter's end to 1: a
    /// third of a plan apart pulls it as far as it goes.
    var pull: Double { min(max((theirs.share - mine.share) * 3, -1), 1) }
}

extension Race {
    var rope: RaceRope { RaceRope(sides) }

    /// Several friends in two sides, so nobody has a place of their own.
    var hasTeams: Bool { kind == .workouts && !more.isEmpty }
}
