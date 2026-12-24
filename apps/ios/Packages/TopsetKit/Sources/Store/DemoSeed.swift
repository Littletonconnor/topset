import Contracts
import Foundation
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

    /// Every lifter a launch can name. Each one is set up, with setup done.
    public enum Scenario: String, CaseIterable, Sendable {
        /// Three weeks in: an upper/lower split twice a week, every lift up
        /// 5 lb a week, a 4-day program Claude built this week, and Claude's
        /// draft of the next block waiting for review.
        case week3
        /// Setup just finished: a program that starts today, nothing logged.
        case firstDay = "first-day"
        /// week3 read in kilograms.
        case kilograms
        /// week3 with the workout in progress: two bench sets logged, the
        /// rest planned. The app reopens it on launch.
        case midWorkout = "mid-workout"
        /// week3's history, but the last workout was five weeks ago and the
        /// program kept running: the comeback after a layoff.
        case layoff
        /// Three weeks logged freestyle, no program and no AI.
        case noProgram = "no-program"
        /// A year of training, twice a week with a lighter week every fourth,
        /// no program: long History, full charts, records.
        case year
        /// no-program's lifts with 12 weeks of runs and walks beside them.
        case runner
        /// week3 with seven friends, both kinds of race running, and results to open.
        case friends
        /// friends, with everyone's workouts for the week done.
        case fullBar = "full-bar"
        /// no-program with one friend who just joined and nothing running.
        case firstFriend = "first-friend"
        /// 13 weeks of a four-day program with nothing missed: the lifter in
        /// the App Store screenshots.
        case store
        /// store with today's workout under way.
        case storeWorkout = "store-workout"
    }

    /// Seeds an empty phone. A phone with a lifter on it is left alone, and
    /// a name that isn't a scenario does nothing.
    public static func apply(_ name: String, to context: ModelContext, now: Date = .now) {
        guard let scenario = Scenario(rawValue: name), Profile(context: context).current() == nil else { return }
        let began = Date.now
        let monday = Calendar.iso.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let profile = Profile(context: context)
        let athlete = profile.create(
            name: "Sam", account: .init(email: nil, appleUserID: nil), goal: .strength, experience: .intermediate)
        athlete.setupStep = nil
        // Health's page comes after a first workout, and these lifters are past theirs.
        profile.preferences(of: athlete).askedForHealth = true
        switch scenario {
        case .week3, .kilograms, .midWorkout, .friends, .fullBar:
            importHistory(csv(now: now), into: context, at: now)
            runClaudeProgram(startOn: weeks(-3, from: monday), in: context, at: now)
        case .firstDay:
            runClaudeProgram(startOn: Calendar.iso.startOfDay(for: now), in: context, at: now)
        case .layoff:
            importHistory(csv(now: now, weeksAgo: 5), into: context, at: now)
            runClaudeProgram(startOn: weeks(-7, from: monday), in: context, at: now)
        case .noProgram, .runner, .firstFriend:
            importHistory(csv(now: now), into: context, at: now)
        case .year:
            importHistory(csv(now: now, weeks: 52, lighterEvery: 4), into: context, at: now)
        case .store, .storeWorkout:
            logStoreBlocks(for: athlete, in: context, at: now)
        }
        if scenario == .runner {
            logRuns(in: context, at: now)
        }
        addFriends(for: scenario, in: context, at: now)
        if scenario == .kilograms {
            profile.setUnits(.kilograms, for: athlete)
        }
        if scenario == .midWorkout {
            startUpperDay(for: athlete, in: context, at: now)
        }
        if scenario == .storeWorkout {
            // Logging 13 weeks takes minutes on a slow Mac: today starts from when that is done.
            startStoreDay(for: athlete, in: context, at: now.addingTimeInterval(Date.now.timeIntervalSince(began)))
        }
        Diagnostics.attempt { try context.save() }
    }

    private static func importHistory(_ csv: String, into context: ModelContext, at now: Date) {
        guard let file = try? HistoryFile.read(csv) else { return }
        HistoryImporter(context: context).apply(file, fileName: "demo seed", at: now)
    }

    /// Claude's 8-week program, started on `startOn`, with its draft of the
    /// next block waiting for review.
    private static func runClaudeProgram(startOn: Date, in context: ModelContext, at now: Date) {
        ProgramBook(context: context).start(
            claudeProgram, startOn: startOn, by: Authorship(name: "Claude", reason: claudeReason, accepted: true),
            at: now)
        context.insert(Proposal(nextBlock(at: now)))
    }

    /// 12 weeks of runs and walks up to today: an outdoor run that grows on
    /// Saturdays, a shorter one on Tuesdays and two treadmill walks most
    /// Thursdays, with one week off. Each mile run is a split.
    private static func logRuns(in context: ModelContext, at now: Date) {
        let log = WorkoutLog(context: context)
        let monday = Calendar.iso.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        for week in 0..<12 where week != 7 {
            let faster = Double(week) * 3
            var outings = [
                RunnerOuting(id: RunExercises.outdoor, day: 1, miles: 3.1, mile: 575 - faster),
                RunnerOuting(id: RunExercises.outdoor, day: 5, miles: 4 + Double(week) * 0.4, mile: 590 - faster),
            ]
            if !week.isMultiple(of: 3) {
                outings.append(RunnerOuting(id: RunExercises.treadmillWalk, day: 3, miles: 1.5, mile: 1080))
                outings.append(
                    RunnerOuting(id: RunExercises.treadmillWalk, day: 3, miles: 0.6, mile: 1140, hour: 8))
            }
            for outing in outings {
                let offset = DateComponents(day: (week - 11) * 7 + outing.day, hour: outing.hour)
                guard let start = Calendar.iso.date(byAdding: offset, to: monday), start < now else { continue }
                log.logRun(
                    RunEntry(
                        exerciseID: outing.id, startedAt: start, metres: outing.miles * RunUnit.mi.metres,
                        seconds: (outing.miles * outing.mile).rounded(),
                        detail: detail(miles: outing.miles, mile: outing.mile, bpm: outing.mile > 900 ? 104 : 148)))
            }
        }
    }

    /// One of runner's runs or walks: the exercise, the day after Monday, how
    /// far, the seconds each mile takes and the hour it starts.
    private struct RunnerOuting {
        let id: String
        let day: Int
        let miles: Double
        let mile: Double
        var hour = 18
    }

    /// Whole miles as splits that speed up a little, then what is left over.
    private static func detail(miles: Double, mile: Double, bpm: Int) -> RunDetailRecord {
        let whole = Int(miles)
        var splits = (0..<whole).map { index in
            RunDetailRecord.Split(
                meters: RunUnit.mi.metres, seconds: Int(mile) + (whole - 1) * 4 - index * 8, avgBpm: bpm + index * 2)
        }
        let rest = miles - Double(whole)
        if rest > 0.05 {
            splits.append(.init(meters: rest * RunUnit.mi.metres, seconds: Int(rest * mile), avgBpm: bpm + 6))
        }
        let steps = mile > 900 ? Int(miles * 2100) : nil
        return RunDetailRecord(
            avgBpm: bpm + 3, maxBpm: bpm + 21, elevationGainM: nil, steps: steps, splits: splits)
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
    /// `weeksAgo` weeks before this one, as CSV in Topset's export shape.
    /// Loads climb 5 lb a week, slowing after 12 weeks; with `lighterEvery`, every that-many-th week
    /// is a lighter week at 90% that the next week picks up from.
    static func csv(now: Date, weeks: Int = 3, weeksAgo: Int = 0, lighterEvery: Int? = nil) -> String {
        let calendar = Calendar.iso
        let monday = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        var lines = ["started_at,ended_at,workout,exercise,type,load_lb,reps,rpe"]
        for week in 0..<weeks {
            let lighter = lighterEvery.map { (week + 1).isMultiple(of: $0) } ?? false
            let climbed = lighterEvery.map { week - week / $0 } ?? week
            for day in days {
                let offset = (week - weeks - weeksAgo) * 7 + day.weekday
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
