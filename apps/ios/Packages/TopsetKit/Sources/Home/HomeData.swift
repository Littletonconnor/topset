import Contracts
import Foundation
import Store
import Training

/// Everything Home's widgets draw, worked out once when the log changes and
/// kept in state, so `body` only reads. Each widget reads its own part and
/// shows its empty state when that part is missing.
nonisolated struct HomeData: Equatable, Sendable {
    /// One lift over the last 12 weeks: its estimated max, and the weight its page leads with.
    struct Lift: Equatable, Sendable {
        let exerciseID: String
        let name: String
        /// The number the lift's page leads with: the best of its last three workouts.
        let e1rmLb: Double
        /// Oldest first.
        let points: [Double]
        /// The line the lift's page draws: the best of three workouts at each
        /// one, light sessions left out, oldest first.
        var trend: [Double] = []
        /// When each point of `trend` was lifted.
        var trendDates: [Date] = []
        /// "Dec 14".
        let asOf: Date
        /// When each of `points` was lifted, oldest first.
        var dates: [Date] = []

        /// The weight lifted (or its help or reps) at each workout, as the lift's page and History's list read it.
        var number: LiftNumber?
        /// How far that has come, in the words of the lift's row in History.
        var gain: LiftGain?

        /// The gain once it is news: as far as the lift's page calls a change, and for one going down, a lift that is
        /// weaker too, because fewer pounds for more reps isn't going backwards.
        var news: LiftGain? {
            let strength = trend.first.flatMap { first in
                first > 0 && trend.count > 1 ? trend.last.map { ($0 - first) / first } : nil
            }
            guard let gain, abs(gain.share(strength: strength)) >= ExerciseHistory.levelShare else { return nil }
            return gain.progress > 0 || (strength ?? -1) < 0 ? gain : nil
        }
    }

    /// The newest record, for Records.
    struct Record: Equatable, Sendable {
        /// The lift's catalog slug, so a tap opens its page.
        let exerciseID: String
        let name: String
        /// "245 × 5".
        let setText: String
        let date: Date
        /// "Dec 13", formatted when Home's data is built rather than on each render.
        let dayText: String
        /// What it beat, when that is in the last 12 weeks.
        var gain: Gain?

        init(exerciseID: String, name: String, setText: String, date: Date) {
            self.exerciseID = exerciseID
            self.name = name
            self.setText = setText
            self.date = date
            dayText = date.formatted(.dateTime.month(.abbreviated).day())
        }
    }

    /// One muscle group's hard sets this week against its target: the floor of its band.
    struct Volume: Equatable, Identifiable, Sendable {
        let group: String
        let sets: Double
        let target: Double
        var id: String { group }
    }

    struct Program: Equatable, Sendable {
        let name: String
        let week: Int
        let weeks: Int
        /// The week after a long break: two sets of each lift.
        var isEasy = false
        /// The day the program begins, while that is still ahead.
        var startsOn: Date?
        /// The workouts finished in each week, week 1 first.
        var done: [Int] = []
        /// The workouts a week asks for.
        var planned = 0
        /// The weeks that are lighter on purpose, counting from 1.
        var easyWeeks: Set<Int> = []
        /// This week's workouts still to do; nil before the program starts.
        var leftThisWeek: Int?

        /// Every workout of the last week is done.
        var isDone: Bool { week >= weeks && leftThisWeek == 0 }
    }

    var now = Date.now
    /// "2026-12-14" for each day lifted in the last 12 weeks.
    var liftedOn: Set<String> = []
    /// The days of those with cardio and no lift, which fill none of the program's days.
    var cardioOnly: Set<String> = []
    /// Weekdays the program trains, 1 for Monday.
    var plannedWeekdays: Set<Int> = []
    /// "Dec 7–13" for this week and each of the 11 before it, newest first,
    /// formatted once here so widget bodies only read them.
    var weekRanges: [String] = []
    /// This month and the two before it, oldest first, for Consistency.
    var months: [MonthDays] = []
    /// Days trained in each of the three months before this one, newest first,
    /// counting only months since the first workout, for your month's challenge.
    var monthsBefore: [Int] = []
    /// Last month's recap in the first week of this one, and in January the year's before it.
    var recaps: [RecapOffer] = []
    /// A new lifter's first month, in the week after it; it takes the recaps' place.
    var firstMonth: FirstMonth?
    var sessionsThisWeek = 0
    var plannedThisWeek: Int?
    /// A program on any days: this program week's days done, in order, and the days left in it.
    var anyDays: AnyDaysWeek?
    var workouts = 0
    /// Those logged in Topset, not brought in from another app or Apple Health.
    var loggedHere = 0
    var firstWorkoutAt: Date?
    var lifts: [String: Lift] = [:]
    /// Every lift with an est. max, the most-trained in the window first.
    var liftRanking: [String] = []
    var latestRecord: Record?
    /// The week `volume` counts is the program's deload, when fewer sets are the plan.
    var isDeload = false
    /// `volume` counts last week, because this one has no workout yet and a
    /// row of zeros on a Monday says nothing.
    var volumeIsLastWeek = false
    /// The program trains for strength, whose fit check doesn't ask for growth's sets.
    var isStrength = false
    var volume: [Volume] = []
    /// `volume` with the muscle furthest behind its target first, then the most sets: the order the card lists them.
    var volumeBehindFirst: [Volume] = []
    var program: Program?
    var lastNight: LastNight?
    var sleepNights = 0
    var sleepWeek: SleepWeek?
    /// The 7-day average Body leads with, and its change in 4 weeks; nil before a weigh-in.
    var bodyTrend: BodyTrend?
    /// Every weigh-in of the last 90 days, oldest first, for Wilks's body weight then and now.
    var bodyweights: [BodyEntry] = []
    /// Wilks on each scale, worked out here so the card only reads; the
    /// lifter's sex picks one. Empty while `wilksMissing` says what it needs.
    var wilks: [Wilks.Scale: WilksReading] = [:]
    var wilksMissing: WilksReading.Missing?
    var goals: [GoalProgress] = []

    /// What `HomeStarter` needs to choose and grow widgets.
    var facts: HomeStarter.Facts {
        var facts = HomeStarter.Facts()
        facts.workouts = workouts
        facts.daysTraining = daysTraining
        facts.hasProgram = program != nil
        facts.records = latestRecord == nil ? 0 : 1
        facts.sleepNights = sleepNights
        facts.weighIns = bodyweights.count
        facts.goals = goals.count
        facts.wilksLifts = Wilks.lifts.count { lifts[$0] != nil }
        return facts
    }

    /// Days since the first workout in the window.
    var daysTraining: Int {
        guard let firstWorkoutAt else { return 0 }
        return Calendar.current.dateComponents([.day], from: firstWorkoutAt, to: now).day ?? 0
    }
}

/// This program week of a program on any days: how many of its days are done,
/// of how many, and how many days are left in the week, today included.
nonisolated struct AnyDaysWeek: Equatable, Sendable {
    let done: Int
    let of: Int
    let daysLeft: Int
}
