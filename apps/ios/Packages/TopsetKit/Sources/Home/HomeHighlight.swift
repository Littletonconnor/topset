import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// One thing Topset noticed in the log, as a card's words and picture: the weight on a lift moving, a record this week, your month's challenge, or last month's recap. Topset works these out
/// itself, so Your progress fills in with no AI.
struct HomeHighlight: Identifiable, Equatable {
    /// What stands behind the words.
    enum Picture: Equatable {
        /// The lifter doing it, with the lift's line rising to them, oldest first; no line for none.
        case lift(String, points: [Double] = [])
        case month(MonthDays)
    }

    let id: String
    /// What it is about: "Back Squat".
    let label: String
    /// Its one number: "Up 11 lb".
    let figure: PictureWords.Figure
    let detail: String?
    let picture: Picture
    let route: HomeRoute
    /// A record set today, whose label is the news.
    var isToday = false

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
                guard let gain = lift.news else { return false }
                return gain.progress < 0 || lift.exerciseID != praised
            }
        if let lift = moved, let gain = lift.news {
            let id = lift.exerciseID
            let points = (lift.number?.line ?? []).filter { $0.date >= data.now.addingTimeInterval(-HomeData.window) }
            found.append(
                HomeHighlight(
                    id: "strength-\(id)", label: lift.name, figure: figure(gain),
                    detail: String(localized: "Since \(gain.from), now \(gain.measure.text(gain.now))"),
                    picture: .lift(id, points: rising(points, gain.measure)), route: .exercise(id: id)))
        }
        if isNews, let record {
            // The same words as a pinned Records chart.
            let card = RecordsWidget(data: data)
            found.append(
                HomeHighlight(
                    id: "\(recordID)\(record.name)-\(record.dayText)", label: card.label,
                    figure: .init(RecordsWidget.loadAndReps(record.setText)), detail: card.detail,
                    picture: .lift(record.exerciseID), route: .exercise(id: record.exerciseID), isToday: card.isToday))
        }
        if let month = monthChallenge(data, size: size) { found.append(month) }
        return found
    }

    /// "Up 20 lb" or "Up 3 reps", or "20 lb less help" on an assisted lift.
    private static func figure(_ gain: LiftGain) -> PictureWords.Figure {
        let size = abs(gain.progress)
        let (number, unit) = (gain.measure.number(size), gain.measure.unit(size) ?? "")
        let isUp = gain.progress > 0
        guard gain.measure != .help else {
            return .init(gain.size, isUp ? String(localized: "less help") : String(localized: "more help"))
        }
        return .init(isUp ? String(localized: "Up \(number)") : String(localized: "Down \(number)"), unit)
    }

    /// The number at each workout as the page would have read it then, so one easy day is no dip; higher is better.
    private static func rising(_ points: [LiftNumber.Point], _ measure: LiftMeasure) -> [Double] {
        points.indices.compactMap { index in
            LiftNumber.current(Array(points[...index]), measure).map { measure.lessIsBetter ? -$0 : $0 }
        }
    }

    /// The first recap not opened yet: "Your November recap" / "14 days trained", over that month's plates.
    static func recap(_ offers: [RecapOffer], in data: HomeData, opened: String) -> HomeHighlight? {
        guard let offer = offers.first(where: { !$0.isOpened(in: opened) }) else { return nil }
        let name =
            switch offer.period {
            case .month(let start): start.formatted(.dateTime.month(.wide))
            case .year(let start): start.formatted(.dateTime.year())
            }
        // A month is offered in the first week of the next one, so it is the month before this one.
        var picture = Picture.lift(data.liftRanking.first ?? "back-squat")
        if case .month = offer.period, let month = data.months.dropLast().last { picture = .month(month) }
        return HomeHighlight(
            id: "recap-\(offer.period.key())", label: String(localized: "Your \(name) recap"),
            figure: .init(
                "\(offer.days)",
                offer.days == 1 ? String(localized: "day trained") : String(localized: "days trained")),
            detail: nil, picture: picture, route: .recap(offer.period))
    }

    /// "Your first month" / "Up 20 lb" / "Machine Chest Press", until it is opened.
    static func firstMonth(_ month: FirstMonth?, opened: String) -> HomeHighlight? {
        guard let month, !RecapOffer.isOpened(FirstMonth.openedKey, in: opened) else { return nil }
        let gain = month.best.flatMap(movedUp)
        return HomeHighlight(
            id: "first-month", label: FirstMonthText.title,
            figure: gain ?? PictureWords.Figure("\(month.workouts)", String(localized: "workouts")),
            detail: gain == nil ? nil : month.best.map { Catalog.name($0.id) },
            picture: .lift(month.best?.id ?? "back-squat"), route: .firstMonth)
    }

    /// "Up 20 lb" or "Up 3 reps", or "20 lb less help" on an assisted lift; nil for a lift that didn't move up.
    private static func movedUp(_ lift: FirstMonth.Lift) -> PictureWords.Figure? {
        switch lift.change {
        case .weight(let pounds) where lift.isAssisted:
            PictureWords.Figure(loadLabel(pounds), String(localized: "less help"))
        case .weight(let pounds):
            PictureWords.Figure(String(localized: "Up \(loadText(pounds))"), WeightUnit.current.symbol)
        case .reps(let reps):
            PictureWords.Figure(
                String(localized: "Up \(reps)"), reps == 1 ? String(localized: "rep") : String(localized: "reps"))
        case .same, .down: nil
        }
    }

    static let monthChallengeID = "month-challenge"

    /// "December challenge" / "9 of 14 days" / "5 to go", from the months
    /// before; nil before a full month of training.
    static func monthChallenge(_ data: HomeData, size: MonthChallenge.Size) -> HomeHighlight? {
        guard let this = data.months.last,
            let challenge = MonthChallenge(
                before: data.monthsBefore, done: this.trained, daysInMonth: this.days.count, size: size)
        else { return nil }
        let (done, target) = (challenge.done, challenge.target)
        return HomeHighlight(
            id: monthChallengeID, label: String(localized: "\(this.fullName) challenge"),
            figure: challenge.reached
                ? .init("\(done)", String(localized: "days"))
                : .init("\(done)", String(localized: "of \(target) days")),
            detail: challenge.reached
                ? reachedDetail(done: done, target: target) : String(localized: "\(target - done) to go"),
            picture: .month(this), route: .calendar)
    }

    /// "Done, 1 past your goal", or "Done, right on your goal".
    static func reachedDetail(done: Int, target: Int) -> String {
        done > target
            ? String(localized: "Done, \(done - target) past your goal") : String(localized: "Done, right on your goal")
    }
}
