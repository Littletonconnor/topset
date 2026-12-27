import Contracts
import Foundation
import Store
import Training

/// What the challenges on one thing say, each named by how it is won: push-ups,
/// reps at a weight, a deck of cards, a hang, a mile and a distance to get to.
enum FeatText {
    /// "First to 100 push-ups", "Most reps at 135 lb", "First to 26.2 miles".
    static func name(_ kind: Race.Kind, aim: RaceAim, unit: WeightUnit = .current) -> String {
        let usual = RaceAim.usual(kind, unit: unit)
        switch kind {
        case .pushUps: return String(localized: "First to \(aim.target ?? usual.target ?? 0) push-ups")
        case .mostReps:
            return String(localized: "Most reps at \(RaceAim.load(aim.loadLb ?? usual.loadLb ?? 0, unit: unit))")
        case .deck: return String(localized: "Deck of cards")
        case .hang: return String(localized: "Longest dead hang")
        case .mile: return String(localized: "Fastest mile")
        case .firstMiles:
            let far = RaceAim.distance(aim.metres ?? usual.metres ?? 0, unit: unit)
            if unit == .kilograms { return String(localized: "First to \(far) km") }
            return far == "1" ? String(localized: "First to 1 mile") : String(localized: "First to \(far) miles")
        default: return ""
        }
    }

    static func name(_ challenge: ChallengeRecord) -> String {
        Race.Kind(challenge.kind).map { name($0, aim: RaceAim(challenge)) } ?? ""
    }

    static func name(_ result: ChallengeResultRecord) -> String {
        Race.Kind(result.kind).map { name($0, aim: RaceAim(result)) } ?? ""
    }

    static func rule(_ kind: Race.Kind) -> String {
        switch kind {
        case .pushUps, .firstMiles: String(localized: "First one there wins")
        case .mostReps: String(localized: "Most reps in a set wins")
        case .deck: String(localized: "Fastest through the deck wins")
        case .hang: String(localized: "Longest hang wins")
        case .mile: String(localized: "Fastest mile wins")
        default: ""
        }
    }

    // MARK: Who is winning

    /// The bold line: "36 to go", "You’re 3 reps ahead", "14 sec to catch Maya", "You’re 2nd of 4",
    /// "You got there first".
    static func headline(_ race: Race) -> String {
        let kind = race.kind
        if let first = race.sides.first(where: \.isFirst) {
            return first.me
                ? String(localized: "You got there first") : String(localized: "\(first.firstName) got there first")
        }
        // The phone knows before the server has said who was first.
        if race.me.isThere(kind, aim: race.game.aim) { return String(localized: "You got there") }
        if race.sides.allSatisfy({ $0.score(kind) == 0 }) { return rule(kind) }
        guard race.more.isEmpty else { return RaceText.place(race) }
        return kind.isFirstThere ? toGo(race) : lead(race)
    }

    private static func toGo(_ race: Race) -> String {
        let aim = race.game.aim
        guard race.kind == .firstMiles else {
            return String(localized: "\(max(0, (aim.target ?? 0) - (race.me.best ?? 0))) to go")
        }
        let left = max(0, FriendsText.gap(aim.metres ?? 0, past: race.me.metres))
        return String(localized: "\(FriendsText.distance(left, tenths: true)) to go")
    }

    private static func lead(_ race: Race) -> String {
        let name = race.friend.firstName
        switch (race.me.best, race.friend.best) {
        case (let mine?, let theirs?):
            guard mine != theirs else { return String(localized: "You’re level") }
            let apart = apart(abs(mine - theirs), kind: race.kind)
            return (mine < theirs) == race.kind.isTimed
                ? String(localized: "You’re \(apart) ahead") : String(localized: "\(apart) to catch \(name)")
        case (let mine?, nil): return String(localized: "\(name) has \(amount(mine, kind: race.kind)) to beat")
        case (nil, let theirs?): return String(localized: "\(amount(theirs, kind: race.kind)) to beat")
        case (nil, nil): return rule(race.kind)
        }
    }

    /// "3 reps", "14 sec", "1:12" for a minute or more.
    private static func apart(_ count: Int, kind: Race.Kind) -> String {
        guard kind != .mostReps else { return amount(count, kind: kind) }
        return count < 60 ? String(localized: "\(count) sec") : FigureText.duration(count)
    }

    // MARK: What each has done

    /// "64 push-ups", "11 reps", "0:58".
    static func amount(_ count: Int, kind: Race.Kind) -> String {
        switch kind {
        case .pushUps: count == 1 ? String(localized: "1 push-up") : String(localized: "\(count) push-ups")
        case .mostReps: count == 1 ? String(localized: "1 rep") : String(localized: "\(count) reps")
        default: FigureText.duration(count)
        }
    }

    /// Beside a name: "64", "11 reps", "0:58", "16.8 mi"; "No go yet" for someone still to have theirs.
    static func figure(_ side: Race.Side, kind: Race.Kind) -> String {
        switch kind {
        case .pushUps: "\(side.best ?? 0)"
        case .firstMiles: FriendsText.distance(side.metres, tenths: true)
        default: side.best.map { amount($0, kind: kind) } ?? String(localized: "No go yet")
        }
    }

    /// On the scoreboard: "64", "7:42", and "–" before a first go.
    static func board(_ side: Race.Side, kind: Race.Kind) -> String {
        switch kind {
        case .pushUps: "\(side.best ?? 0)"
        case .mostReps: side.best.map { "\($0)" } ?? "–"
        default: side.best.map(FigureText.duration) ?? "–"
        }
    }

    /// What the scoreboard shows, for VoiceOver: "You 64, Maya 51".
    static func spoken(_ sides: [Race.Side], kind: Race.Kind) -> String {
        sides.map { "\($0.me ? String(localized: "You") : $0.firstName) \(figure($0, kind: kind))" }
            .joined(separator: ", ")
    }

    // MARK: How it ended

    /// "You got there first", "Maya got there first", "You won", "It’s a tie".
    static func title(_ outcome: ChallengeOutcome, winner: Race.Side) -> String {
        guard outcome != .tied else { return String(localized: "It’s a tie") }
        return switch (winner.me, winner.isFirst) {
        case (true, true): String(localized: "You got there first")
        case (true, false): String(localized: "You won")
        case (false, true): String(localized: "\(winner.firstName) got there first")
        case (false, false): String(localized: "\(winner.firstName) won")
        }
    }

    /// In the list of past ones: "88 push-ups", "9 reps", "7:42", "13.1 mi".
    static func score(_ member: ResultMemberRecord, kind: ChallengeResultRecord.Kind) -> String {
        guard let kind = Race.Kind(kind) else { return "" }
        if kind == .firstMiles { return FriendsText.distance(member.metres ?? 0, tenths: true) }
        return member.score > 0 || kind == .pushUps
            ? amount(Int(member.score), kind: kind) : String(localized: "No go")
    }

    // MARK: On its page

    /// Once it is counted: "20 push-ups added", "0:47 hang saved".
    static func counted(_ go: ChallengeGo, kind: Race.Kind) -> String {
        let amount = amount(go.amount, kind: kind)
        return go.kind == .add
            ? String(localized: "\(amount) added")
            : go.kind == .hang ? String(localized: "\(amount) hang saved") : String(localized: "\(amount) deck saved")
    }

    /// Under the time to beat: "Maya’s time", "Your best".
    static func time(of side: Race.Side) -> String {
        side.me ? String(localized: "Your best") : String(localized: "\(side.firstName)’s time")
    }

    /// What counts, when the picture and the headline don’t say it already.
    static func note(_ race: Race) -> String? {
        switch race.kind {
        case .mostReps:
            guard let lift = race.exerciseID, let load = race.game.aim.loadLb else { return nil }
            return String(localized: "Your best set of \(Catalog.name(lift)) at \(RaceAim.load(load)) counts.")
        case .mile: return String(localized: "Only your fastest mile counts.")
        case .deck: return String(localized: "Only your fastest deck counts.")
        default: return nil
        }
    }
}

extension Race.Side {
    /// They have done all of what it is to.
    func isThere(_ kind: Race.Kind, aim: RaceAim) -> Bool {
        switch kind {
        case .pushUps: aim.target.map { (best ?? 0) >= $0 } ?? false
        case .firstMiles: aim.metres.map { metres >= $0 } ?? false
        default: false
        }
    }
}
