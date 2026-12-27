import Contracts
import DesignSystem
import Store

/// What a challenge with several friends adds: a place for everyone, and a
/// colour of their own for the friends of a friend.
extension Race {
    /// The most friends one challenge takes.
    static let mostFriends = 9

    /// Someone and the place they hold; people level with each other share one.
    struct Placed: Identifiable, Equatable {
        let place: Int
        let side: Side
        var id: String { side.id }
    }

    /// Everyone from first place down, the lifter first among those level.
    static func placed(_ sides: [Side], kind: Kind) -> [Placed] {
        let order = sides.sorted { ($0.score(kind), $0.me ? 1 : 0) > ($1.score(kind), $1.me ? 1 : 0) }
        // Level means it reads the same, to the tenth it is written to.
        let ahead = { (one: Side, other: Side) in
            one.score(kind) > other.score(kind)
                && RaceText.figure(one, kind: kind) != RaceText.figure(other, kind: kind)
        }
        return order.map { side in Placed(place: 1 + order.count { ahead($0, side) }, side: side) }
    }

    /// The lifts everyone trains hard enough for a challenge, from each friend's
    /// own list of what they share with the lifter, in the first one's order.
    static func lifts(_ shared: [[SharedLiftRecord]]) -> [SharedLiftRecord] {
        guard let first = shared.first else { return [] }
        let others = shared.dropFirst().map { Set($0.filter(\.canRace).map(\.exerciseID)) }
        return first.filter { lift in lift.canRace && others.allSatisfy { $0.contains(lift.exerciseID) } }
    }

    /// Everyone's colour by athlete id: a friend keeps theirs, and someone the
    /// lifter isn't friends with takes the next one free.
    static func colors(_ members: [ChallengeMemberRecord], known: [String: PlateColor]) -> [String: PlateColor] {
        colors(members.filter { !$0.me }.map(\.athleteID), known: known)
    }

    static func colors(_ others: [String], known: [String: PlateColor]) -> [String: PlateColor] {
        var colors = known.filter { others.contains($0.key) }
        for id in others where colors[id] == nil {
            let taken = Set(colors.values)
            let free = (1..<PlateColor.allCases.count).first { !taken.contains(PlateColor(place: $0)) }
            colors[id] = PlateColor(place: free ?? colors.count + 1)
        }
        return colors
    }
}

extension Race.Side {
    /// What a place is decided on.
    func score(_ kind: Race.Kind) -> Double {
        switch kind {
        case .workouts: share
        case .lift: gain
        case .distance: along
        case .minutes: Double(minutes)
        case .ball: play.won ? 1 : 0
        // A row beats any number of squares, and a finished card says whose came first.
        case .bingo: Double(play.squares.count + (play.line.isEmpty ? 0 : 10) + (play.won ? 10 : 0))
        case .sun: Double(done)
        case .relay: metres
        case .match: Double(RacePlay.mostLetters - play.letters)
        // Whoever got there first won it, however far anyone goes after.
        case .firstMiles: isFirst ? .greatestFiniteMagnitude : metres
        case .pushUps: isFirst ? .greatestFiniteMagnitude : Double(best ?? 0)
        case .mostReps, .hang: Double(best ?? 0)
        // The fewest seconds first, and nobody ahead of someone who has had a go.
        case .deck, .mile: best.map { 100_000 / Double($0) } ?? 0
        }
    }
}
