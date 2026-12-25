import Contracts
import Foundation
import Store

/// The line in a game's panel: what moves it on, and what to do about it.
extension GameText {
    /// - Parameter now: for when a throw was, and when an answer is due.
    static func note(_ race: Race, now: Date = .now) -> String {
        guard race.hasStarted else { return how(race) }
        return switch race.kind {
        case .ball: ball(race, now: now)
        case .bingo: String(localized: "Squares tick themselves off as you train.")
        case .sun: race.game.sun.map(sun) ?? how(race)
        case .relay: relay(race)
        case .match: match(race, now: now)
        case .workouts, .lift, .distance, .minutes: ""
        }
    }

    /// How a game goes, for an invite and for one that hasn't started.
    static func how(_ race: Race) -> String {
        switch race.kind {
        case .ball:
            String(
                localized:
                    "A workout, or 20 minutes of cardio, lets you throw the ball to a friend. Whoever holds it when \(last(race)) ends loses."
            )
        case .bingo:
            String(
                localized: "One card for everyone. Training ticks squares off, and the first to three in a row wins.")
        case .sun:
            String(
                localized:
                    "Every workout lifts the sun and every night it sinks. Keep it up through \(last(race)) and you all win."
            )
        case .relay:
            String(
                localized:
                    "Walk or run your leg, then the next one gets the baton. Reach the flag by \(last(race)) and you all win."
            )
        case .match:
            String(
                localized:
                    "Someone calls a bodyweight set. Do your share of it in two days or take a letter. Spell LIFT and you’re out."
            )
        case .workouts, .lift, .distance, .minutes: RaceText.rule(race.kind)
        }
    }

    /// "Sunday", "Jan 4".
    private static func last(_ race: Race) -> String {
        ChallengeText.day(race.to, from: LocalDate.string(for: .now))
    }

    private static func ball(_ race: Race, now: Date) -> String {
        guard let ball = race.game.ball, let holder = race.holder else { return how(race) }
        guard holder.me else {
            return String(
                localized:
                    "\(holder.firstName) trains, then picks who gets it. Whoever holds it when \(last(race)) ends loses."
            )
        }
        guard race.catchers.isEmpty else { return String(localized: "You trained, so it’s yours to throw.") }
        let how = String(localized: "Finish a workout, or 20 minutes of cardio, to throw it.")
        guard let thrower = race.sides.first(where: { $0.id == ball.fromID }) else { return how }
        let day = FriendsText.day(LocalDate.string(for: ball.since), now: now)
        let when =
            Calendar.current.isDate(ball.since, inSameDayAs: now)
                || Calendar.current.isDate(ball.since, inSameDayAs: now.addingTimeInterval(-86_400))
            ? day.lowercased() : String(localized: "on \(day)")
        return String(localized: "\(thrower.firstName) threw it to you \(when).") + " " + how
    }

    private static func sun(_ sun: SunRecord) -> String {
        guard sun.setOn == nil else { return String(localized: "It sank faster than you all trained.") }
        guard sun.byMorning <= 0 else {
            return String(localized: "A workout, or 20 minutes of cardio, lifts it. It sinks a little every night.")
        }
        return sun.byMorning + sun.lift > 0
            ? String(localized: "One workout from anyone keeps it up tonight.")
            : String(localized: "It takes more than one of you to keep it up tonight.")
    }

    private static func relay(_ race: Race) -> String {
        guard let holder = race.holder else { return String(localized: "Everyone’s leg is done.") }
        if holder.me { return String(localized: "Walks and runs move the baton while you have it.") }
        let order = inOrder(race)
        let next = order.firstIndex { $0.id == holder.id }.flatMap { order.dropFirst($0 + 1).first }
        return next?.me == true
            ? String(localized: "You’re next, once \(holder.firstName) hands it over.")
            : race.me.finishedLeg
                ? String(localized: "Your leg is done.") : String(localized: "You’ll get it when it’s your leg.")
    }

    private static func match(_ race: Race, now: Date) -> String {
        guard let match = race.game.match, let due = match.dueAt else { return how(race) }
        let day = due.formatted(.dateTime.weekday(.wide))
        let time = String(localized: "\(day) at \(due.formatted(date: .omitted, time: .shortened))")
        guard let move = match.move, let amount = match.amount else {
            return race.callsNow
                ? String(localized: "Do a set, then call it by \(time). Everyone else gets their own share of it.")
                : String(localized: "They have until \(time) to call a set.")
        }
        let caller = race.sides.first { $0.id == match.callerID }
        let did =
            caller?.me == true
            ? String(localized: "You did \(set(amount, of: move)).")
            : String(localized: "\(caller?.firstName ?? "") did \(set(amount, of: move)).")
        guard race.owesAnswer, let target = race.me.play.target else { return did }
        return did + " "
            + String(
                localized:
                    "\(set(target, of: move).capitalizedFirst) is the same share of your best. Answer by \(time).")
    }
}

extension String {
    /// "A 1:30 plank" to start a sentence.
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
