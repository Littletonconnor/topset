import Contracts
import Foundation
import Store

/// What a challenge's result page says, worked out once from the stored
/// result: what it was and when, who won, the reader's own line first and
/// everyone else after, each with the days they trained when the challenge
/// ran a week or less, and the trophies it earned.
struct ChallengeRevealText: Equatable {
    struct Line: Identifiable, Equatable {
        let id: String
        /// "You", or a friend's first name.
        let name: String
        let fullName: String
        let me: Bool
        let won: Bool
        /// "300 points", "4 of 4 days", "↑3.1% · 1.4× usual pace", "12.4 mi".
        let score: String
        /// One per day of the challenge, Monday first, true for a day trained;
        /// nil past a week, or for a result from before days were kept.
        let days: [Bool]?
        /// A race's place, 1 for first; people who tie share it. Nil outside a race.
        var place: Int?
        /// A duel's pace as a share of the faster one's, 0 to 1. Nil outside a duel.
        var share: Double?
    }

    /// How the page ends, by kind: two people side by side, a race's places
    /// landing third to first, a duel's paces growing, or a group's bar filling.
    enum Ending: Equatable {
        case pair, race, duel, together
    }

    /// A goal's planned days trained of planned, everyone together.
    struct Together: Equatable {
        let trained: Int
        let planned: Int
        var reached: Bool { planned > 0 && trained >= planned }
    }

    /// "Workouts duel with Alex · Dec 14 to Dec 20".
    let kicker: String
    /// "You won the workouts duel", "Alex won the lift duel", "Tied the race week", "Goal reached".
    let headline: String
    let lines: [Line]
    let ending: Ending
    /// A goal's group total; nil for anything else, or a result from before days were kept.
    let together: Together?
    let trophies: [TrophyKind]
    /// The day letters over the discs, when any line has days.
    let letters: [String]
    let won: Bool
    /// The result as a share card: the reader's own score and outcome, every
    /// friend in it only "a friend", so a share names nobody else.
    let share: ShareMoment

    init(_ result: ChallengeResultRecord, calendar: Calendar = .current) {
        let span = Self.span(from: result.from, to: result.to, calendar: calendar)
        let others = result.members.filter { !$0.me }
        let what = Self.what(result, others: others)
        kicker =
            "\(what) · \(FriendsText.day(result.from, calendar: calendar)) to \(FriendsText.day(result.to, calendar: calendar))"
        headline = Self.headline(result)
        // A local copy: the closures below may not read `self` before every stored property is set.
        let ending = Self.ending(result.kind)
        self.ending = ending
        // A race lists everyone by place; every other ending puts the reader first.
        let ordered =
            ending == .race
            ? result.members.sorted { $0.score > $1.score } : result.members.filter(\.me) + others
        let fastest = result.members.map(\.score).max() ?? 0
        var lines = ordered.map { member in
            Line(
                id: member.athleteID, name: member.me ? "You" : FriendsText.firstName(member.displayName),
                fullName: member.displayName, me: member.me, won: member.outcome == .won,
                score: Self.score(member, kind: result.kind),
                days: span.flatMap { dates in member.days.map { trained in dates.map { Set(trained).contains($0) } } },
                share: ending == .duel && fastest > 0 ? max(0, member.score) / fastest : nil)
        }
        if ending == .race {
            for index in lines.indices {
                let score = ordered[index].score
                lines[index].place = 1 + ordered.filter { $0.score > score }.count
            }
        }
        self.lines = lines
        together = Self.together(result)
        trophies = result.trophies
        letters =
            span.map { dates in
                dates.map { date in
                    LocalDate.date(from: date, calendar: calendar).map {
                        calendar.veryShortWeekdaySymbols[calendar.component(.weekday, from: $0) - 1]
                    } ?? ""
                }
            } ?? []
        won = result.outcome == .won && ![.goal, .milesGoal, .both].contains(result.kind)
        let own = lines.first(where: \.me)?.score ?? ""
        let dates =
            "\(FriendsText.day(result.from, calendar: calendar)) to \(FriendsText.day(result.to, calendar: calendar))"
        share = ShareMoment(
            kind: .challenge, kicker: Self.shareKicker(result), title: Self.shareTitle(result, others: others.count),
            exerciseID: result.kind == .duel ? result.exerciseID : nil, headline: own, headlineWithoutWeights: own,
            detail: dates, detailWithoutWeights: dates)
    }

    static func ending(_ kind: ChallengeResultRecord.Kind) -> Ending {
        switch kind {
        case .week, .miles: .pair
        case .both: .together
        case .duel: .duel
        case .leagueWeek, .season, .milesWeek, .milesRace: .race
        case .goal, .milesGoal: .together
        }
    }

    /// A goal's days, summed over everyone who kept them; nil for a miles goal.
    static func together(_ result: ChallengeResultRecord) -> Together? {
        guard result.kind == .goal || result.kind == .both else { return nil }
        let kept = result.members.compactMap { member in
            member.trained.flatMap { trained in member.planned.map { (trained, $0) } }
        }
        guard !kept.isEmpty else { return nil }
        return Together(trained: kept.map(\.0).reduce(0, +), planned: kept.map(\.1).reduce(0, +))
    }

    /// "You won the workouts duel, 300 to 240": a workouts duel's two points totals,
    /// the higher first, after the outcome; any other result reads as Friends
    /// writes it.
    static func headline(_ result: ChallengeResultRecord) -> String {
        let outcome = ChallengeText.outcome(result)
        guard result.kind == .week, result.members.count == 2 else { return outcome }
        let points = result.members.map { Int($0.score.rounded()) }.sorted(by: >)
        return "\(outcome), \(points[0]) to \(points[1])"
    }

    /// "Workouts duel with Alex", "Bench press duel with Alex", "Workouts race week", "Workouts together".
    static func what(_ result: ChallengeResultRecord, others: [ResultMemberRecord]) -> String {
        let with = others.count == 1 ? others.first.map { " with \(FriendsText.firstName($0.displayName))" } ?? "" : ""
        switch result.kind {
        case .week: return "Workouts duel\(with)"
        case .both: return "Week together\(with)"
        case .duel: return "\(ChallengeText.title(.duel, exerciseID: result.exerciseID))\(with)"
        case .miles: return "\(ChallengeArrival.distanceTitle) duel\(with)"
        case .leagueWeek: return "Workouts race week"
        case .season: return "Workouts race season"
        case .goal: return "Workouts together"
        case .milesGoal: return "\(ChallengeArrival.distanceTitle) together"
        case .milesWeek: return "\(ChallengeArrival.distanceTitle) race week"
        case .milesRace: return "\(ChallengeArrival.distanceTitle) race"
        }
    }

    /// A week's or a goal's days trained of planned beside the points, so the
    /// score says what earned it: "4 of 4 days · 300 points".
    static func score(_ member: ResultMemberRecord, kind: ChallengeResultRecord.Kind) -> String {
        let base = ChallengeText.resultScore(member, kind: kind)
        guard kind == .week || kind == .leagueWeek, let trained = member.trained, let planned = member.planned,
            planned > 0
        else { return base }
        return "\(trained) of \(planned) days · \(base)"
    }

    /// Every date from `from` to `to`, when that is seven days or fewer.
    static func span(from: String, to: String, calendar: Calendar) -> [String]? {
        guard var day = LocalDate.date(from: from, calendar: calendar),
            let last = LocalDate.date(from: to, calendar: calendar), day <= last
        else { return nil }
        var dates: [String] = []
        while day <= last {
            guard dates.count < 7 else { return nil }
            dates.append(LocalDate.string(for: day, calendar: calendar))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { return nil }
            day = next
        }
        return dates
    }
}

extension ChallengeRevealText {
    /// "Won", "Tied", "Reached", "Played", over the card's title.
    static func shareKicker(_ result: ChallengeResultRecord) -> String {
        let goal = [.goal, .milesGoal, .both].contains(result.kind)
        switch result.outcome {
        case .won: return goal ? "Reached" : "Won"
        case .tied: return "Tied"
        case .lost: return goal ? "Played to the end" : "Played"
        }
    }

    /// "Workouts duel with a friend", "Bench press duel with a friend", "Workouts race week with 5 friends".
    static func shareTitle(_ result: ChallengeResultRecord, others: Int) -> String {
        let with = others == 1 ? " with a friend" : others > 1 ? " with \(others) friends" : ""
        switch result.kind {
        case .week: return "Workouts duel\(with)"
        case .both: return "Week together\(with)"
        case .duel: return "\(ChallengeText.title(.duel, exerciseID: result.exerciseID))\(with)"
        case .miles: return "\(ChallengeArrival.distanceTitle) duel\(with)"
        case .leagueWeek: return "Workouts race week\(with)"
        case .season: return "Workouts race season\(with)"
        case .goal: return "Workouts together\(with)"
        case .milesGoal: return "\(ChallengeArrival.distanceTitle) together\(with)"
        case .milesWeek: return "\(ChallengeArrival.distanceTitle) race week\(with)"
        case .milesRace: return "\(ChallengeArrival.distanceTitle) race\(with)"
        }
    }
}
