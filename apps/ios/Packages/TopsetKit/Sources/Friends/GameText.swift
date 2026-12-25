import Contracts
import Foundation
import Store
import Training

/// What the games say about how they stand, apart from the views so each line is tested.
enum GameText {
    /// The bold line on a game's card and page: "You’ve got the ball", "One square from bingo", "Almost down",
    /// "3.4 mi to hand over", "Your turn: 20".
    static func headline(_ race: Race) -> String {
        guard race.hasStarted else { return RaceText.youAnd(race) }
        return switch race.kind {
        case .ball: ball(race)
        case .bingo: bingo(race)
        case .sun: race.game.sun.map(sun) ?? RaceText.name(race.kind)
        case .relay: relay(race)
        case .match: match(race)
        case .workouts, .lift, .distance, .minutes: RaceText.standing(race)
        }
    }

    private static func ball(_ race: Race) -> String {
        guard let holder = race.holder else { return RaceText.name(race.kind) }
        guard holder.me else { return String(localized: "\(holder.firstName) has the ball") }
        return race.catchers.isEmpty
            ? String(localized: "You’ve got the ball") : String(localized: "Who gets the ball?")
    }

    private static func bingo(_ race: Race) -> String {
        if !race.me.play.line.isEmpty { return String(localized: "Bingo") }
        if let first = race.others.first(where: { !$0.play.line.isEmpty }) {
            return String(localized: "\(first.firstName) got bingo")
        }
        return switch race.me.play.toBingo {
        case ...1: String(localized: "One square from bingo")
        case 2: String(localized: "Two squares from bingo")
        default: String(localized: "Three in a row wins")
        }
    }

    private static func sun(_ sun: SunRecord) -> String {
        if sun.setOn != nil { return String(localized: "The sun went down") }
        if sun.byMorning <= 0 { return String(localized: "Almost down") }
        return switch sun.height {
        case 0.66...: String(localized: "High in the sky")
        case 0.33...: String(localized: "Holding up")
        default: String(localized: "Getting low")
        }
    }

    private static func relay(_ race: Race) -> String {
        guard let holder = race.holder else { return String(localized: "You reached the flag") }
        guard holder.me else { return String(localized: "\(holder.firstName) has the baton") }
        let left = FriendsText.distance(holder.toHandOver, tenths: true)
        return race.game.order.last == holder.id
            ? String(localized: "\(left) to the flag") : String(localized: "\(left) to hand over")
    }

    private static func match(_ race: Race) -> String {
        guard let match = race.game.match else { return RaceText.name(race.kind) }
        if race.me.play.letters >= RacePlay.mostLetters { return String(localized: "You spelled LIFT") }
        if match.dueAt == nil {
            let left = race.sides.filter { $0.play.letters < RacePlay.mostLetters }
            return left.count == 1 && left.first?.me == true ? String(localized: "You’re the last one in") : over
        }
        if race.callsNow { return String(localized: "Your call") }
        guard let move = match.move else {
            let caller = race.sides.first { $0.id == match.callerID }?.firstName ?? ""
            return String(localized: "Waiting for \(caller)’s call")
        }
        if race.owesAnswer, let target = race.me.play.target {
            return String(localized: "Your turn: \(amount(target, of: move))")
        }
        let owing = race.others.filter { $0.play.target != nil && $0.play.answer == nil }
        return owing.isEmpty ? over : String(localized: "Waiting for \(RaceText.who(owing))")
    }

    private static var over: String { String(localized: "That’s the last call") }

    // MARK: What each has done

    /// Beside a name: "5 squares", "3 of 4 days", "1.6 of 5 mi", "2 letters".
    static func figure(_ side: Race.Side, kind: Race.Kind) -> String {
        switch kind {
        case .ball: return side.play.won ? String(localized: "Passed it on") : String(localized: "Held the ball")
        case .bingo:
            let count = side.play.squares.count
            return count == 1 ? String(localized: "1 square") : String(localized: "\(count) squares")
        case .sun: return String(localized: "\(side.done) of \(side.planned) days")
        case .relay: return leg(side)
        case .match:
            let count = side.play.letters
            return count == 0
                ? String(localized: "No letters")
                : count == 1 ? String(localized: "1 letter") : String(localized: "\(count) letters")
        case .workouts, .lift, .distance, .minutes: return RaceText.figure(side, kind: kind)
        }
    }

    /// "Done", "1.6 mi of 5 mi", "3 mi leg" for someone still waiting for the baton.
    private static func leg(_ side: Race.Side) -> String {
        guard let leg = side.play.leg else { return FriendsText.distance(side.metres, tenths: true) }
        if side.finishedLeg { return String(localized: "Done") }
        let whole = FriendsText.distance(leg, tenths: true)
        return side.metres > 0 || side.play.hasBaton
            ? String(localized: "\(FriendsText.distance(side.metres, tenths: true)) of \(whole)")
            : String(localized: "\(whole) leg")
    }

    /// Everyone in it: what they have done once it is on, or whether they have answered.
    static func rows(_ race: Race) -> [RacePeople.Row] {
        guard race.hasStarted else {
            return race.others.map { side in
                RacePeople.Row(
                    side: side, detail: side.isIn ? String(localized: "Is in") : String(localized: "Hasn’t answered"))
            }
        }
        let people = race.game.order.isEmpty || race.kind != .relay ? race.sides : inOrder(race)
        return RaceStandings.rows(people, waiting: race.waiting, kind: race.kind)
    }

    /// The runners as they carry the baton.
    static func inOrder(_ race: Race) -> [Race.Side] {
        race.game.order.compactMap { id in race.sides.first { $0.id == id } }
    }

    // MARK: Bodyweight sets

    /// "20", "1:30" for a hold.
    static func amount(_ amount: Int, of move: MatchMove) -> String {
        move.isHeld ? FigureText.duration(amount) : "\(amount)"
    }

    /// "20 push-ups", "a 1:30 plank".
    static func set(_ amount: Int, of move: MatchMove) -> String {
        switch move {
        case .pushUp: amount == 1 ? String(localized: "1 push-up") : String(localized: "\(amount) push-ups")
        case .squat: amount == 1 ? String(localized: "1 squat") : String(localized: "\(amount) squats")
        case .plank: String(localized: "a \(FigureText.duration(amount)) plank")
        case .wallSit: String(localized: "a \(FigureText.duration(amount)) wall sit")
        }
    }

    static func name(_ move: MatchMove) -> String { Catalog.name(move.rawValue) }
}
