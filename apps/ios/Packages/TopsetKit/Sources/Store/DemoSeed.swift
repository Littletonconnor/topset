import Contracts
import Foundation
import HistoryFiles
import SwiftData
import Training

/// Lifters in the states Topset has to get right, for checking a build in the
/// Simulator without an account or a network: `pnpm ios:run --seed <name>`
/// launches a debug build with `-TopsetSeed <name>`, and screenshots use
/// week3. The history is loaded through Import, so it is ordinary history.
/// Release builds never call it.
@MainActor
public enum DemoSeed {
    /// The launch argument's key, as `UserDefaults` reads it.
    public static let key = "TopsetSeed"

    /// Every lifter a launch can name. Each one is past Welcome.
    public enum Scenario: String, CaseIterable, Sendable {
        /// Three weeks in: an upper/lower split twice a week, every lift up
        /// 5 lb a week, a 4-day program Claude built this week, and Claude's
        /// draft of the next program waiting for review.
        case week3
        /// The last week of an 8-week program with goals on its main lifts: Today asks what's next.
        case lastWeek = "last-week"
        /// Three weeks into a muscle program with a bench that won't move: Today asks to fix one thing.
        case stuck
        /// The same program with a squat that won't move and two weeks of short nights: Today says to sleep more.
        case shortSleep = "short-sleep"
        /// The same with good nights and runs that nearly doubled: Today says to do fewer leg sets.
        case moreRuns = "more-runs"
        /// The same with everything going up: Today says to change nothing.
        case allGood = "all-good"
        /// week3 with four weeks of a weight goal behind them, gaining too fast.
        case gaining
        /// The same lifter a week after the bench hurt their shoulder, with an easier lift standing in.
        case sore
        /// Five months in, with chest on 8, 12 and now 16 sets a week: Today says 12 did best.
        case ownSets = "own-sets"
        /// Four weeks into Strong by Percent with every squat made: Today offers a bigger max.
        case percent
        /// Six weeks of building behind them: today is the day they test squat, bench and deadlift.
        case maxDay = "max-day"
        /// The same lifter eight days before it: today's one heavy squat sets the attempts.
        case maxWeek = "max-week"
        /// Four weeks into an upper/lower split with a long run this morning, as every week, and legs tomorrow:
        /// Today offers to swap two days.
        case longRun = "long-run"
        /// Four weeks into lifting for the first time: Today opens their first month.
        case firstMonth = "first-month"
        /// Three weeks into the first of three phases, with a program of three more from Claude to review.
        case phases
        /// An account made a moment ago and nothing else: Today offers a program and Get set up.
        case justSignedUp = "just-signed-up"
        /// First day with a program: it starts today, nothing logged.
        case firstDay = "first-day"
        /// week3 read in kilograms.
        case kilograms
        /// week3 with the workout in progress: two bench sets logged, the
        /// rest planned. The app reopens it on launch.
        case midWorkout = "mid-workout"
        /// no-program with a workout just started that holds one lift of each
        /// kind Topset logs, a superset and warm-ups, every set filled in and none logged.
        case everyKind = "every-kind"
        /// week3's history, but the last workout was five weeks ago and the
        /// program kept running: the comeback after a layoff.
        case layoff
        /// The program with its third week half done and the fourth missed: ten days off.
        case timeOff = "time-off"
        /// Three weeks logged freestyle, no program and no AI.
        case noProgram = "no-program"
        /// A year of training, twice a week with a lighter week every fourth,
        /// no program: long History, full charts, records.
        case year
        /// no-program's lifts with 12 weeks of runs, walks and spin classes beside them.
        case runner
        /// week3 with seven friends, both kinds of race running, and results to open.
        case friends
        /// friends, with Maya and Jo on the same program and two of its workouts done this week.
        case together
        /// friends, with everyone's workouts for the week done.
        case fullBar = "full-bar"
        /// friends, with the five games running in place of everything else.
        case games
        /// no-program with one friend who just joined and nothing running.
        case firstFriend = "first-friend"
        /// Six years, fifty friends, a program of 26 seven-day weeks and every name as long as it can be, in kilograms.
        case limits
        /// 13 weeks of a four-day program with nothing missed: the lifter in
        /// the App Store screenshots.
        case store
        /// store with today's workout under way.
        case storeWorkout = "store-workout"
    }

    /// Seeds an empty phone. A phone with a lifter on it is left alone, and
    /// a name that isn't a scenario does nothing.
    public static func apply(
        _ name: String, to context: ModelContext, now: Date = .now, defaults: UserDefaults = .standard
    ) {
        guard let scenario = Scenario(rawValue: name), Profile(context: context).current() == nil else { return }
        let began = Date.now
        let monday = Calendar.iso.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let profile = Profile(context: context)
        if scenario == .justSignedUp {
            profile.create(name: "Sam", account: .none)
            return
        }
        let athlete = profile.create(
            name: "Sam", account: .init(email: nil, appleUserID: nil), goal: .strength, experience: .intermediate)
        // Health's page comes after a first workout, and these lifters are past theirs.
        profile.preferences(of: athlete).askedForHealth = true
        switch scenario {
        case .justSignedUp: break
        case .week3, .kilograms, .midWorkout, .friends, .together, .fullBar, .games, .gaining, .sore:
            importHistory(csv(now: now), into: context, at: now)
            runClaudeProgram(startOn: weeks(-3, from: monday), in: context, at: now)
        case .lastWeek:
            importHistory(csv(now: now, weeks: 7), into: context, at: now)
            runClaudeProgram(startOn: weeks(-7, from: monday), in: context, at: now)
            setGoals(in: context, at: now)
        case .phases:
            runPhases(startOn: weeks(-2, from: monday), in: context, at: now)
        case .stuck:
            runStuckProgram(for: athlete, in: context, at: now)
        case .shortSleep, .moreRuns, .allGood:
            if let habits = Habits(scenario) { runWithHabits(habits, for: athlete, in: context, at: now) }
        case .ownSets:
            findOwnSets(for: athlete, in: context, at: now)
        case .percent:
            runPercentProgram(in: context, at: now)
        case .maxDay, .maxWeek:
            buildToMaxDay(scenario == .maxDay ? 0 : 8, in: context, at: now, defaults: defaults)
        case .longRun:
            runLongBeforeLegs(in: context, at: now)
        case .firstMonth:
            athlete.experience = .new
            importHistory(firstMonth(now: now), into: context, at: now)
        case .firstDay:
            runClaudeProgram(startOn: Calendar.iso.startOfDay(for: now), in: context, at: now)
        case .layoff: stopForFiveWeeks(in: context, at: now)
        case .timeOff: missAWeek(in: context, at: now)
        case .noProgram, .runner, .firstFriend, .everyKind:
            importHistory(csv(now: now), into: context, at: now)
        case .year:
            importHistory(csv(now: now, weeks: 52, lighterEvery: 4), into: context, at: now)
        case .limits: fillToLimits(athlete, in: context, at: now)
        case .store, .storeWorkout:
            logStoreBlocks(for: athlete, in: context, at: now)
        }
        if scenario == .runner { logRuns(in: context, at: now) }
        addFriends(for: scenario, in: context, at: now)
        if scenario == .gaining { gainTooFast(in: context, at: now, defaults: defaults) }
        if scenario == .sore { hurtShoulder(in: context, at: now, defaults: defaults) }
        if scenario == .kilograms { profile.setUnits(.kilograms, for: athlete) }
        if scenario == .midWorkout { startUpperDay(for: athlete, in: context, at: now) }
        if scenario == .everyKind { startEveryKind(for: athlete, in: context, at: now) }
        if scenario == .storeWorkout {
            // Logging 13 weeks takes minutes on a slow Mac: today starts from when that is done.
            startStoreDay(for: athlete, in: context, at: now.addingTimeInterval(Date.now.timeIntervalSince(began)))
        }
        Diagnostics.attempt { try context.save() }
    }

    static func importHistory(_ csv: String, into context: ModelContext, at now: Date) {
        guard let file = try? HistoryFile.read(csv) else { return }
        HistoryImporter(context: context).apply(file, fileName: "demo seed", at: now)
    }

    private static func weeks(_ count: Int, from monday: Date) -> Date {
        Calendar.iso.date(byAdding: .day, value: count * 7, to: monday) ?? monday
    }

    private static let days: [(name: String, weekday: Int, lifts: [(String, Double, Int)])] = [
        ("Upper", 0, [("Barbell Bench Press", 185, 8), ("Barbell Row", 155, 10), ("Overhead Press", 115, 8)]),
        ("Lower", 3, [("Back Squat", 245, 6), ("Romanian Deadlift", 205, 8), ("Leg Press", 360, 12)]),
    ]

    /// Pounds gained after `climbs` weeks of progress: 5 lb a week for the
    /// first 12, then 5 lb a month, as an intermediate's progress slows.
    private static func gain(afterClimbing climbs: Int) -> Double {
        Double(climbs <= 12 ? climbs * 5 : 60 + (climbs - 12) / 4 * 5)
    }

    /// `weeks` finished weeks of the upper/lower split, the last one ending
    /// before `end`, or before this week, as CSV in Topset's export shape.
    /// Loads climb 5 lb a week, slowing after 12 weeks; with `lighterEvery`, every that-many-th week
    /// is a lighter week at 90% that the next week picks up from.
    static func csv(now: Date, weeks: Int = 3, before end: Date? = nil, lighterEvery: Int? = nil) -> String {
        let calendar = Calendar.iso
        let monday = end ?? calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        var lines = ["started_at,ended_at,workout,exercise,type,load_lb,reps,rpe"]
        for week in 0..<weeks {
            let lighter = lighterEvery.map { (week + 1).isMultiple(of: $0) } ?? false
            let climbed = lighterEvery.map { week - week / $0 } ?? week
            for day in days {
                let offset = (week - weeks) * 7 + day.weekday
                guard let date = calendar.date(byAdding: DateComponents(day: offset, hour: 7), to: monday) else {
                    continue
                }
                let started = date.formatted(.iso8601)
                let ended = date.addingTimeInterval(58 * 60).formatted(.iso8601)
                for (exercise, load, reps) in day.lifts {
                    let full = load + gain(afterClimbing: climbed)
                    let weekLoad = HistoryExport.number(lighter ? (full * 0.9 / 5).rounded() * 5 : full)
                    lines.append(
                        "\(started),\(ended),\(day.name),\(exercise),warmup,\(HistoryExport.number(load / 2)),5,")
                    for rpe in lighter ? ["6", "6", "7"] : ["7", "8", "9"] {
                        lines.append("\(started),\(ended),\(day.name),\(exercise),working,\(weekLoad),\(reps),\(rpe)")
                    }
                }
            }
        }
        return lines.joined(separator: "\n")
    }
}
