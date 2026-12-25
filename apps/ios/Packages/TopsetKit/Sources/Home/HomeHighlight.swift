import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// One thing Topset noticed in the log, written as a sentence: a lift's
/// estimated max moving, a record this week, your month's challenge, or last month's recap. Topset works these out
/// itself, so Your progress fills in with no AI.
struct HomeHighlight: Identifiable, Equatable {
    let id: String
    let mark: ProgressMark
    let sentence: String
    let detail: String
    /// The line beside a strength highlight, oldest first; empty for none.
    let points: [Double]
    let route: HomeRoute

    /// The line beside a lift, green as on the lift's own page.
    var picture: ProgressPicture? { points.count > 1 ? .line(points, tint: Palette.statusUp) : nil }

    /// A record from the last week, which a pinned Records chart shows too.
    var isRecord: Bool { id.hasPrefix(Self.recordID) }

    private static let recordID = "record-"

    /// The highlights for this week, a lift first. A lift counts once its line
    /// moves as far as its own page calls a change, and a record older than a
    /// week is old news. The lift is the most-trained one that moved and is not
    /// on a pinned card; one whose new best is news itself isn't praised twice.
    static func from(
        _ data: HomeData, skipping pinned: Set<String> = [], size: MonthChallenge.Size = .challenging
    ) -> [HomeHighlight] {
        var found: [HomeHighlight] = []
        let record = data.latestRecord
        let isNews = record.map { data.now.timeIntervalSince($0.date) < 7 * 86_400 } ?? false
        let praised = isNews ? record?.exerciseID : nil
        let moved = data.liftRanking.lazy.filter { !pinned.contains($0) }.compactMap { data.lifts[$0] }
            .first { lift in
                guard let change = lift.trendChangeLb else { return false }
                return change < 0 || lift.exerciseID != praised
            }
        if let lift = moved, let change = lift.trendChangeLb, let now = lift.trend.last {
            let id = lift.exerciseID
            let amount = loadLabel(abs(change), whole: true)
            found.append(
                HomeHighlight(
                    id: "strength-\(id)", mark: .lift(id),
                    sentence: change > 0 ? "\(lift.name) is up \(amount)" : "\(lift.name) is down \(amount)",
                    detail: "Est. max \(loadLabel(now, whole: true)) · 12 weeks", points: lift.trend,
                    route: .exercise(id: id)))
        }
        if isNews, let record {
            found.append(
                HomeHighlight(
                    id: "\(recordID)\(record.name)-\(record.dayText)", mark: .symbol("star.fill", tint: Palette.record),
                    sentence: "New best on \(record.name)", detail: "\(record.setText) · \(record.dayText)",
                    points: [], route: .exercise(id: record.exerciseID)))
        }
        if let month = monthChallenge(data, size: size) { found.append(month) }
        return found
    }

    /// The first recap not opened yet: "Your November recap" / "14 days trained".
    static func recap(_ offers: [RecapOffer], opened: String) -> HomeHighlight? {
        guard let offer = offers.first(where: { !$0.isOpened(in: opened) }) else { return nil }
        let name =
            switch offer.period {
            case .month(let start): start.formatted(.dateTime.month(.wide))
            case .year(let start): start.formatted(.dateTime.year())
            }
        return HomeHighlight(
            id: "recap-\(offer.period.key())", mark: .symbol("calendar"), sentence: "Your \(name) recap",
            detail: offer.days == 1 ? "1 day trained" : "\(offer.days) days trained", points: [],
            route: .recap(offer.period))
    }

    /// "Your first month" / "Machine Chest Press is up 20 lb", until it is opened.
    static func firstMonth(_ month: FirstMonth?, opened: String) -> HomeHighlight? {
        guard let month, !RecapOffer.isOpened(FirstMonth.openedKey, in: opened) else { return nil }
        return HomeHighlight(
            id: "first-month", mark: month.best.map { .lift($0.id) } ?? .symbol("calendar"),
            sentence: FirstMonthText.title, detail: FirstMonthText.headline(month), points: [], route: .firstMonth)
    }

    static let monthChallengeID = "month-challenge"

    /// "Train 14 days in December" / "9 so far · 5 to go", from the months
    /// before; nil before a full month of training.
    static func monthChallenge(_ data: HomeData, size: MonthChallenge.Size) -> HomeHighlight? {
        guard let this = data.months.last,
            let challenge = MonthChallenge(
                before: data.monthsBefore, done: this.trained, daysInMonth: this.days.count, size: size)
        else { return nil }
        let month = data.now.formatted(.dateTime.month(.wide))
        let left = challenge.target - challenge.done
        return HomeHighlight(
            id: monthChallengeID, mark: .symbol(challenge.reached ? "checkmark.seal" : "calendar"),
            sentence: challenge.reached
                ? "\(month)’s challenge done" : "Train \(challenge.target) days in \(month)",
            detail: challenge.reached
                ? reachedDetail(done: challenge.done, target: challenge.target)
                : "\(challenge.done) so far · \(left) to go",
            points: [], route: .calendar)
    }

    /// "9 days, 1 past your goal", or "8 days, right on your goal".
    static func reachedDetail(done: Int, target: Int) -> String {
        done > target ? "\(done) days, \(done - target) past your goal" : "\(done) days, right on your goal"
    }
}
