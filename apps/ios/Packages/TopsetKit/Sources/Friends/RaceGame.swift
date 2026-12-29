import Contracts
import Foundation

/// Where one of the games stands beside its people, as the server worked it
/// out: who has the ball, bingo's card, how high the sun is, or whose call it is. Empty until it starts.
struct RaceGame: Equatable {
    var ball: BallRecord?
    /// Whoever has the ball, or was left with it.
    var holderID: String?
    /// A friend the lifter is about to throw it to.
    var throwingTo: String?
    /// Bingo's nine squares, from the top left.
    var card: [BingoSquare] = []
    var sun: SunRecord?
    /// A finished one: whether the sun stayed up; nil while it goes on.
    var keptUp: Outcome?
    var match: MatchRecord?
    /// Everyone in the order they carry a relay's baton.
    var order: [String] = []
    /// What it is played to.
    var aim = RaceAim()
    /// The deck, from the first card, for deck of cards.
    var deck: [PlayingCardRecord] = []
    /// It has begun or is over, so everyone has a number to show.
    var hasScores = false
    /// The rack of bars has a hole for each new best, not each half percent.
    var countsHoles = false

    enum Outcome { case kept, lost }

    init(aim: RaceAim = RaceAim()) { self.aim = aim }

    init(_ challenge: ChallengeRecord) {
        ball = challenge.ball
        holderID = challenge.ball?.holderID
        card = challenge.card ?? []
        sun = challenge.sun
        match = challenge.match
        order = challenge.members.filter { $0.state == .joined }.map(\.athleteID)
        aim = RaceAim(challenge)
        deck = challenge.deck ?? []
        hasScores = challenge.state == .running
    }
}

/// What someone has done in a game; nothing for the other kinds.
struct RacePlay: Equatable {
    /// Bingo's squares ticked, 0 to 8 from the top left, and the first three in a row.
    var squares: [Int] = []
    var line: [Int] = []
    /// A relay's leg in metres; nil until it starts.
    var leg: Double?
    var hasBaton = false
    /// Letters taken in Match me, 0 to 4.
    var letters = 0
    /// What the call comes to for them; nil when it isn't theirs to answer.
    var target: Int?
    var answer: ChallengeMemberRecord.MatchAnswer?
    var bests: [MatchMove: Int] = [:]
    /// Of a finished one.
    var won = false

    /// The letters that spell someone out.
    static let mostLetters = 4

    init() {}

    init(_ member: ChallengeMemberRecord) {
        squares = member.squares ?? []
        line = member.line ?? []
        leg = member.legM
        hasBaton = member.baton
        letters = member.letters ?? 0
        target = member.target
        answer = member.answer
        bests = (member.bests ?? []).reduce(into: [:]) { $0[$1.move] = $1.best }
    }

    init(_ member: ResultMemberRecord) {
        squares = member.squares ?? []
        line = member.line ?? []
        leg = member.legM
        letters = member.letters ?? 0
        won = member.outcome == .won
    }

    /// How many more squares make three in a row.
    var toBingo: Int {
        let ticked = Set(squares)
        return Self.lines.map { $0.count { !ticked.contains($0) } }.min() ?? 3
    }

    static let lines = [
        [0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6],
    ]
}

extension Race.Side {
    /// A game counts only what the server has: a walk may be another runner's leg.
    func playing(_ member: ChallengeMemberRecord) -> Race.Side {
        var side = self
        (side.done, side.planned) = (member.trained ?? 0, max(1, member.planned ?? 1))
        (side.metres, side.play) = (member.metres ?? 0, RacePlay(member))
        return side
    }

    /// They have carried the baton as far as they were asked to.
    var finishedLeg: Bool { play.leg.map { metres >= $0 } ?? false }

    /// What is left of their leg, in metres.
    var toHandOver: Double { max(0, (play.leg ?? 0) - metres) }
}

extension Race {
    /// The game is on: the server has dealt the card, started the clock or cut the legs.
    var hasStarted: Bool {
        switch kind {
        case .ball: game.ball != nil
        case .bingo: !game.card.isEmpty
        case .sun: game.sun != nil
        case .match: game.match != nil
        case .relay: me.play.leg != nil
        default: stage == .on
        }
    }

    /// Whoever has the ball, or the baton.
    var holder: Side? {
        kind == .relay ? sides.first(where: \.play.hasBaton) : sides.first { $0.id == game.ball?.holderID }
    }

    /// It is the lifter everyone waits for.
    var isMyTurn: Bool {
        switch kind {
        case .ball, .relay: holder?.me == true
        case .match: callsNow || owesAnswer
        case .sun: game.sun.map { $0.setOn == nil && $0.byMorning <= 0 } ?? false
        default: false
        }
    }

    /// The lifter's call is waited for.
    var callsNow: Bool { game.match.map { $0.dueAt != nil && $0.move == nil && $0.callerID == me.id } ?? false }

    /// The lifter has a call to match.
    var owesAnswer: Bool { game.match?.dueAt != nil && me.play.target != nil && me.play.answer == nil }

    /// Whom the lifter can throw the ball to, now that they have trained.
    var catchers: [Side] {
        guard let ball = game.ball, ball.canThrow, ball.holderID == me.id else { return [] }
        return others.filter { ball.toIDs.contains($0.id) }
    }

    /// The game with the ball on its way to whoever is picked, or the first
    /// friend who can catch it; as it stands while the lifter can't throw.
    func throwing(to picked: String?) -> RaceGame {
        var game = self.game
        let ids = catchers.map(\.id)
        game.throwingTo = ids.first { $0 == picked } ?? ids.first
        return game
    }
}

extension MatchMove {
    /// What the same share of someone's best comes to, in whole reps or 5
    /// seconds, as the server works it out: for showing a call before it is made.
    func target(amount: Int, best: Int, theirs: Int) -> Int {
        let step = isHeld ? 5 : 1
        let share = min(1, Double(amount) / Double(max(best, 1)))
        return max(step, Int((share * Double(theirs) / Double(step)).rounded()) * step)
    }

    /// A best to go by for someone who hasn't done one.
    var usual: Int {
        switch self {
        case .pushUp: 12
        case .squat: 25
        case .plank: 45
        case .wallSit: 40
        }
    }
}

extension RaceGame {
    /// How a finished one ended: the ball with whoever lost, and the sun up or down.
    init(_ result: ChallengeResultRecord) {
        card = result.card ?? []
        order = result.members.map(\.athleteID)
        aim = RaceAim(result)
        hasScores = true
        switch result.kind {
        case .ball:
            holderID = result.members.first { $0.outcome == .lost }?.athleteID
        case .sun: keptUp = result.outcome == .won ? .kept : .lost
        default: break
        }
    }
}
