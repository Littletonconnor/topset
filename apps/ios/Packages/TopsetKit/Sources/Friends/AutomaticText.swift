import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// Every line the challenges that start themselves say, kept apart from their views so each wording is tested.
enum AutomaticText {
    typealias Kind = Automatic.Kind
    typealias Standing = Automatic.Standing

    /// The name is how you win it.
    static func name(_ kind: Kind) -> String {
        switch kind {
        case .plan: String(localized: "Finish your plan")
        case .miles: String(localized: "Most \(ChallengeArrival.distanceWord)")
        case .minutes: String(localized: "Most cardio")
        case .fastestMile: String(localized: "Fastest mile")
        case .newBests: String(localized: "Most new bests")
        }
    }

    /// What counts, under the name while it is off.
    static func rule(_ kind: Kind) -> String {
        switch kind {
        case .plan: String(localized: "Most of your week’s sets done")
        case .miles: String(localized: "Walks and runs")
        case .minutes: String(localized: "Minutes, any kind")
        case .fastestMile: String(localized: "Your best one counts")
        case .newBests: String(localized: "On any lift")
        }
    }

    /// Under the name on the page of switches: what counts, when it starts, or how the lifter stands.
    static func row(_ automatic: Automatic, today: String) -> String {
        let challenge = automatic.challenge
        guard challenge.on else { return rule(challenge.kind) }
        if let starts = challenge.startsOn, starts > today {
            return ChallengeText.timing(startsOn: starts, endsOn: starts, today: today)
        }
        return automatic.standings.count > 1 ? standing(automatic) : rule(challenge.kind)
    }

    /// "3 on", or "Off".
    static func howMany(_ record: AutomaticChallengesRecord) -> String {
        let on = record.challenges.count(where: \.on)
        return on == 0 ? String(localized: "Off") : String(localized: "\(on) on")
    }

    // MARK: How the lifter stands

    /// "You’re first of 3", "2.4 mi behind Maya", "You and Maya are tied".
    static func standing(_ automatic: Automatic) -> String {
        guard let leader = automatic.standings.first, (leader.score ?? 0) > 0 else {
            return automatic.isWeekly
                ? String(localized: "Go first this week") : String(localized: "Go first this month")
        }
        guard let me = automatic.me, let place = me.place, (me.score ?? 0) > 0 else {
            return String(localized: "\(first(leader)) leads with \(figure(leader, automatic.kind))")
        }
        let tied = automatic.standings.filter { !$0.me && $0.place == place }
        if !tied.isEmpty { return areTied(tied.map(first)) }
        let trained = automatic.standings.count { $0.place != nil }
        guard place > 1, let above = automatic.rival else {
            return trained > 1
                ? String(localized: "You’re first of \(trained)") : String(localized: "You’re out in front")
        }
        guard let apart = apart(above, me, automatic.kind) else {
            return automatic.kind == .plan
                ? String(localized: "You’re \(RaceText.ordinal(place)) of \(trained)") : areTied([first(above)])
        }
        return String(localized: "\(apart) behind \(first(above))")
    }

    /// The bold line on its card and its page: on the first day of a new one, that it starts.
    static func title(_ automatic: Automatic, today: String) -> String {
        guard isNew(automatic, today: today) else { return standing(automatic) }
        return automatic.isWeekly
            ? String(localized: "A new week starts today") : String(localized: "A new month starts today")
    }

    /// Beside it: "Most miles, every week · 2 days left", or on the first day who won the last one.
    static func detail(_ automatic: Automatic, today: String) -> String {
        if isNew(automatic, today: today), let last = last(automatic) { return last }
        guard let now = automatic.challenge.now else { return often(automatic) }
        return "\(often(automatic)) · \(ChallengeText.timing(startsOn: now.from, endsOn: now.to, today: today))"
    }

    /// Who won the last one, in the panel; nil on the first day of a new one, when the line above the title says it.
    static func lastInPanel(_ automatic: Automatic, today: String) -> String? {
        isNew(automatic, today: today) ? nil : last(automatic)
    }

    private static func isNew(_ automatic: Automatic, today: String) -> Bool {
        automatic.challenge.now?.from == today && automatic.challenge.last != nil
    }

    /// "Most miles, every week".
    private static func often(_ automatic: Automatic) -> String {
        let what = name(automatic.kind)
        return automatic.isWeekly ? String(localized: "\(what), every week") : String(localized: "\(what), every month")
    }

    /// "Maya won last week by 1.2 mi", "You and Maya tied last week", "Jo won December"; nil before one has a result.
    static func last(_ automatic: Automatic) -> String? {
        guard let last = automatic.challenge.last else { return nil }
        let winners = last.standings.filter { $0.place == 1 }
        guard let winner = winners.first else { return nil }
        let when = automatic.isWeekly ? String(localized: "last week") : month(last.from)
        guard winners.count == 1 else {
            let names = (winners.filter(\.me) + winners.filter { !$0.me }).map(first)
            return String(localized: "\(names.formatted(.list(type: .and))) tied \(when)")
        }
        let next = last.standings.first { $0.place == 2 }
        let margin = next.flatMap { ($0.score ?? 0) > 0 ? apart(winner, $0, automatic.kind) : nil }
        return margin.map { String(localized: "\(first(winner)) won \(when) by \($0)") }
            ?? String(localized: "\(first(winner)) won \(when)")
    }

    /// Between two of them, as it is written beside their names; nil when that reads the same, and for plans, which are each their own size.
    private static func apart(_ better: Standing, _ other: Standing, _ kind: Kind) -> String? {
        let (more, less) = (better.score ?? 0, other.score ?? 0)
        switch kind {
        case .plan: return nil
        case .miles:
            let gap = FriendsText.gap(more, past: less)
            return gap > 0 ? FriendsText.distance(gap, tenths: true) : nil
        case .minutes: return FriendsText.minutes(Int(more - less))
        case .fastestMile: return String(localized: "\(Int(less - more)) sec")
        case .newBests: return LeaderText.bests(Int(more - less))
        }
    }

    private static func areTied(_ names: [String]) -> String {
        let everyone = [String(localized: "You")] + names
        return String(localized: "\(everyone.formatted(.list(type: .and))) are tied")
    }

    private static func first(_ standing: Standing) -> String {
        standing.me ? String(localized: "You") : FriendsText.firstName(standing.displayName)
    }

    // MARK: Its page

    /// Beside a name: "31 of 48 sets", "9.2 mi", "95 min", "7:18", "4 new bests"; what is still to come with nothing yet.
    static func figure(_ standing: Standing, _ kind: Kind) -> String {
        guard standing.place != nil else { return String(localized: "Not yet") }
        let score = standing.score ?? 0
        switch kind {
        case .plan: return String(localized: "\(Int(score)) of \(standing.planned ?? 0) sets")
        case .miles: return FriendsText.distance(score, tenths: true)
        case .minutes: return FriendsText.minutes(Int(score))
        case .fastestMile: return score > 0 ? FigureText.duration(Int(score)) : String(localized: "No mile yet")
        case .newBests: return LeaderText.bests(Int(score))
        }
    }

    /// Under the list, what a small plate is: "A week won in December".
    static func weekWon(_ period: AutomaticChallengesRecord.Period) -> String {
        String(localized: "A week won in \(month(period.from))")
    }

    /// "2nd, You, 9.2 mi, 1 week won".
    static func spoken(_ standing: Standing, _ kind: Kind) -> String {
        let weeks = standing.weeksWon
        let won =
            weeks == 0 ? nil : weeks == 1 ? String(localized: "1 week won") : String(localized: "\(weeks) weeks won")
        return [standing.place.map(RaceText.ordinal), first(standing), figure(standing, kind), won]
            .compactMap { $0 }.joined(separator: ", ")
    }

    // MARK: A friend's, and a month won

    /// "Maya turned on Most miles".
    static func asks(_ friend: String, _ kind: Kind) -> String {
        String(localized: "\(FriendsText.firstName(friend)) turned on \(name(kind))")
    }

    static func again(_ challenge: AutomaticChallengesRecord.Challenge) -> String {
        challenge.every == .week
            ? String(localized: "A new one starts every Monday") : String(localized: "A new one starts every month")
    }

    /// "You won January".
    static func title(_ win: AutomaticChallengesRecord.Win) -> String {
        String(localized: "You won \(month(win.month))")
    }

    /// "Most miles, 3 weeks of 4", "Fastest mile, 7:18".
    static func detail(_ win: AutomaticChallengesRecord.Win) -> String { "\(name(win.kind)), \(how(win))" }

    /// "3 weeks of 4", "7:18", "6 new bests".
    static func how(_ win: AutomaticChallengesRecord.Win) -> String {
        if let won = win.weeksWon, let weeks = win.weeks {
            return won == 1 ? String(localized: "1 week of \(weeks)") : String(localized: "\(won) weeks of \(weeks)")
        }
        let score = Int(win.score ?? 0)
        return win.kind == .fastestMile ? FigureText.duration(score) : LeaderText.bests(score)
    }

    /// "January".
    private static func month(_ day: String) -> String {
        LocalDate.date(from: day).map { $0.formatted(.dateTime.month(.wide)) } ?? ""
    }
}
