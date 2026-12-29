import Contracts
import Foundation
import SwiftData
import Training

/// Everything at once, as long and as heavy as Topset takes it: six years of four workouts a week in
/// kilograms, exercises and days with the longest names, daily weigh-ins, a year of cardio, a program of 26
/// seven-day weeks and fifty friends. What a page looks like, and how fast it opens, when nothing is small.
extension DemoSeed {
    /// Forty characters, the most a name can have.
    static let longestName = "Maximiliana Featherstonehaugh-Cholmondel"
    static let longestLift = "Chest Supported Single Arm Dumbbell Row With Three Second Pause, Neutral Grip"

    static func fillToLimits(_ athlete: Athlete, in context: ModelContext, at now: Date) {
        athlete.displayName = longestName
        Profile(context: context).setUnits(.kilograms, for: athlete)
        importHistory(yearsOfWorkouts(now: now, years: 6), into: context, at: now)
        let monday = Calendar.iso.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let start = Calendar.iso.date(byAdding: .day, value: -7 * 11, to: monday) ?? monday
        ProgramBook(context: context).start(
            longestProgram, startOn: start, by: Authorship(name: "Claude", reason: claudeReason, accepted: true),
            at: start)
        for back in 0..<730 {
            let date = now.addingTimeInterval(-Double(back) * 86_400)
            let pounds = 372.4 - Double(back) * 0.06 + Double(back * 7919 % 30) / 10
            context.insert(
                BodyMetric(
                    MetricRecord(
                        type: .bodyweightLb, value: pounds, measuredAt: date, localDate: LocalDate.string(for: date),
                        deleted: false)))
        }
        logYearOfCardio(in: context, at: now)
        addCrowd(in: context, at: now)
        var draft = nextBlock(at: now)
        draft.payload = .newProgram(longestProgram)
        context.insert(Proposal(draft))
    }

    private static func addCrowd(in context: ModelContext, at now: Date) {
        var newest = WorkoutQuery.completed()
        newest.fetchLimit = 1
        let demo = DemoFriends(
            now: now, lastWorkout: Diagnostics.attempt { try context.fetch(newest) }?.first?.id)
        let state = FriendsState(at: now)
        context.insert(state)
        if let tab = demo.crowdTab { state.apply(tab, at: now) }
        state.apply(
            FriendSharingRecord(days: true, workouts: true, strength: true, weights: true, friendsOfFriends: .on))
        if let challenges = demo.crowdChallenges {
            state.apply(challenges)
            // Or Today opens under the last result's page.
            state.markSeen(Set(challenges.past.map(\.id)))
        }
        state.apply(demo.automatic)
        state.apply(demo.crowdMonth)
        state.apply(demo.crowdLeaderboard)
        state.apply(FriendLinkRecord(code: "DEM0SAM123", url: "https://mcp.gettopset.app/f/DEM0SAM123"))
        if let page = demo.crowdPage { context.insert(FriendPageState(page, at: now)) }
    }

    /// Two outings a week for a year: a 10 km run and a walk as long as a marathon.
    private static func logYearOfCardio(in context: ModelContext, at now: Date) {
        let log = WorkoutLog(context: context)
        for week in 0..<52 {
            for (day, id, metres, seconds) in [
                (1, RunExercises.outdoor, 10_000.0, 3300.0), (3, RunExercises.treadmillWalk, 42_195, 30_600),
            ] {
                let start = now.addingTimeInterval(-Double(week * 7 + day) * 86_400 - 3600)
                log.logRun(RunEntry(exerciseID: id, startedAt: start, metres: metres, seconds: seconds))
            }
        }
    }

    private static let limitDays: [(name: String, day: Int, lifts: [(String, Double)])] = [
        (
            "Lower body strength and posterior chain", 0,
            [("Back Squat", 705), ("Romanian Deadlift", 605), ("Leg Press", 1405), (longestLift, 120)]
        ),
        ("Push", 1, [("Barbell Bench Press", 495), ("Overhead Press", 315), ("Triceps Bar Pushdown", 200)]),
        ("Pull", 3, [("Deadlift", 805), ("Barbell Row", 405), ("Lat Pulldown", 300), ("Dumbbell Curl", 100)]),
        (
            "Upper", 5,
            [("Close Grip Bench Press", 405), ("Dumbbell Bench Press", 180), ("Dumbbell Lateral Raise", 60)]
        ),
    ]

    private static func yearsOfWorkouts(now: Date, years: Int) -> String {
        let monday = Calendar.iso.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        var lines = ["started_at,ended_at,workout,exercise,type,load_lb,reps,rpe"]
        let weeks = years * 52
        for week in 0..<weeks {
            for day in limitDays {
                let offset = DateComponents(day: (week - weeks) * 7 + day.day, hour: 7)
                guard let date = Calendar.iso.date(byAdding: offset, to: monday) else { continue }
                let times = "\(date.formatted(.iso8601)),\(date.addingTimeInterval(11_040).formatted(.iso8601))"
                for (exercise, top) in day.lifts {
                    // From half the weight to all of it, with a dip every fifth week.
                    let climbed = 0.5 + 0.5 * Double(week) / Double(weeks) - (week % 5 == 4 ? 0.05 : 0)
                    let load = HistoryExport.number((top * climbed / 5).rounded() * 5)
                    for rpe in 7...10 {
                        lines.append("\(times),\(day.name),\"\(exercise)\",working,\(load),\(13 - rpe),\(rpe)")
                    }
                }
            }
        }
        return lines.joined(separator: "\n")
    }

    /// A name for each day of the week, all of them long.
    private static let longestDays = [
        "Posterior chain and back", "Chest, shoulders and triceps", "Quads, calves and abdominals",
        "Upper back and rear shoulders", "Paused squats and leg accessories", "Close-grip bench and upper arms",
        "Overhead strength and carries",
    ]

    /// 26 weeks of seven days, eight exercises each, every name and note as long as it can be.
    static var longestProgram: ProgramSpec {
        var spec = claudeProgram
        spec.name = "Off-season strength and hypertrophy for a late spring meet"
        spec.weeks = 26
        spec.deload = PlanDeload(weeks: [4, 8, 13, 17, 21, 26])
        let lifts = claudeProgram.days.flatMap(\.prescriptions).filter { $0.exerciseID != "plank" }
        spec.days = Weekday.allCases.enumerated().map { index, weekday in
            var slots = (0..<8).map { lifts[(index * 3 + $0) % lifts.count] }
            var seen: Set<String> = []
            slots = slots.filter { seen.insert($0.exerciseID).inserted }
            for place in slots.indices {
                slots[place].note =
                    "Brace before you unrack, sit between your hips, keep the bar over mid-foot and stand up fast. Stop two reps short of a grind today."
            }
            return ProgramDay(
                dayKey: "day\(index)", name: longestDays[index], weekday: weekday, prescriptions: slots)
        }
        return spec
    }
}
