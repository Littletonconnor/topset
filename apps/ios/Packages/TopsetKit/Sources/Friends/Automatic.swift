import Contracts
import DesignSystem
import Foundation
import Store

/// A challenge that starts itself, ready to draw: everyone in it this week or month in their own colour.
struct Automatic: Identifiable, Equatable {
    typealias Kind = AutomaticChallengesRecord.Kind
    typealias Standing = AutomaticChallengesRecord.Standing

    let challenge: AutomaticChallengesRecord.Challenge
    /// Each person's colour by athlete id.
    let colors: [String: PlateColor]

    var id: Kind { challenge.kind }
    var kind: Kind { challenge.kind }
    var isWeekly: Bool { challenge.every == .week }
    /// The best first; empty until it has started.
    var standings: [Standing] { challenge.now?.standings ?? [] }
    var me: Standing? { standings.first(where: \.me) }

    /// The ones that are on with a friend in them, the closest between the lifter and whoever is next to them first.
    static func running(_ record: AutomaticChallengesRecord, colors: [String: PlateColor]) -> [Automatic] {
        record.challenges.filter { $0.on && ($0.now?.standings.count ?? 0) > 1 }
            .map { Automatic(challenge: $0, colors: colors) }.sorted { $0.gap < $1.gap }
    }

    /// Whoever is right above the lifter, or right under them when they lead.
    var rival: Standing? {
        guard let place = me?.place else { return standings.first { !$0.me && $0.place != nil } }
        let others = standings.filter { !$0.me && $0.place != nil }
        return others.last { ($0.place ?? 0) < place } ?? others.first
    }

    /// How far apart the two are, as a share of the better one, 0 for tied; 1 while either has nothing yet.
    var gap: Double {
        guard let mine = me.map(rank), let theirs = rival.map(rank), max(mine, theirs) > 0 else { return 1 }
        return abs(mine - theirs) / max(mine, theirs)
    }

    /// The more the better, whatever it counts.
    private func rank(_ standing: Standing) -> Double {
        guard let score = standing.score, score > 0 else { return 0 }
        switch kind {
        case .plan: return standing.planned.map { score / Double(max($0, 1)) } ?? 0
        case .fastestMile: return 1 / score
        case .miles, .minutes, .newBests: return score
        }
    }

    // MARK: Its picture

    /// The trail to a flag that is the end of your plan, the trail, the track, a mile, or a bar each that goes up a hole a new best.
    var picture: Race.Kind {
        switch kind {
        case .plan: .firstMiles
        case .miles: .distance
        case .minutes: .minutes
        case .fastestMile: .mile
        case .newBests: .lift
        }
    }

    var game: RaceGame {
        var game = RaceGame(aim: kind == .plan ? RaceAim(metres: Self.flag) : RaceAim())
        game.hasScores = true
        game.countsHoles = kind == .newBests
        return game
    }

    /// How far along the trail a finished plan is drawn.
    private static let flag = 1000.0
    /// A hole in the rack.
    private static let hole = 0.5

    /// As many faces as a challenge sent by hand can have.
    private static let drawn = 11

    /// Who the picture has room for: the lifter and the best of the others.
    var pictured: [Race.Side] { Array(sides.prefix(Self.drawn)) }

    /// Everyone in it, the lifter first.
    var sides: [Race.Side] {
        (standings.filter(\.me) + standings.filter { !$0.me }).enumerated().map { place, standing in
            var side = Self.side((standing.athleteID, standing.displayName, standing.me), colors: colors, place: place)
            let score = standing.score ?? 0
            switch kind {
            case .plan: side.metres = rank(standing) * Self.flag
            case .miles: side.metres = score
            case .minutes: side.minutes = Int(score)
            case .fastestMile: side.best = standing.score.map { Int($0) }
            case .newBests: side.gain = score * Self.hole
            }
            return side
        }
    }

    /// Someone in one, in their own colour, before what they have done is counted.
    static func side(_ who: (id: String, name: String, me: Bool), colors: [String: PlateColor], place: Int)
        -> Race.Side
    {
        Race.Side(id: who.id, name: who.name, me: who.me, color: colors[who.id] ?? PlateColor(place: place))
    }
}
