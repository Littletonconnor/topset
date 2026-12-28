import Contracts
import Foundation
import SwiftData
import Training

/// Fills a practice database: a bench day this lifter trains today, in
/// round numbers for their unit, and the weeks before it when a page needs them.
@MainActor
struct PracticeSeed {
    /// The lift every page is about.
    static let mainLift = "barbell-bench-press"
    /// Its place in the practice program.
    static let mainSlot = "bench.1"

    let context: ModelContext
    let athlete: Athlete
    let now: Date

    private var unit: WeightUnit { athlete.preferences?.units ?? .pounds }

    /// Someone like the real lifter, asked to rate their sets only if they are, on a usual gym. Everything that reaches
    /// outside the app is off, and so are warm-ups, so set 1 is a working set.
    static func lifter(like lifter: Athlete, in context: ModelContext) -> Athlete {
        let profile = Profile(context: context)
        let athlete = profile.create(
            name: lifter.displayName,
            account: Profile.Account(email: nil, appleUserID: nil, athleteID: AthleteID(rawValue: Athlete.practiceID)),
            goal: lifter.goal, experience: lifter.experience)
        profile.setUnits(lifter.preferences?.units ?? .pounds, for: athlete)
        let preferences = profile.preferences(of: athlete)
        preferences.liveActivity = false
        preferences.notifyRestDone = false
        preferences.notifyStillRunning = false
        preferences.suggestWarmups = false
        preferences.rpePrompt = lifter.preferences?.rpePrompt ?? .working
        preferences.progression = .double
        profile.save()
        return athlete
    }

    // MARK: The program

    /// Starts the practice program so today is one of its days, and logs each
    /// week before this one, with a frame between weeks for the page on screen.
    func startProgram(weeksAgo: Int) async {
        let calendar = Calendar.current
        guard let start = calendar.date(byAdding: .day, value: -7 * weeksAgo, to: calendar.startOfDay(for: now)) else {
            return
        }
        ProgramBook(context: context).start(program, startOn: start, at: start)
        for week in stride(from: weeksAgo, to: 0, by: -1) {
            guard let date = calendar.date(byAdding: .day, value: -7 * week, to: now) else { continue }
            let lighter = Double(week) * athlete.stepLb
            await Self.frame()
            logAll(of: open(at: date, benchLb: benchLb - lighter), benchReps: 10)
        }
    }

    /// Lets the screen draw between two steps of the seeding.
    private static func frame() async {
        // Cancelled only as the guide closes, and then the seeding just finishes.
        try? await Task.sleep(for: .milliseconds(16))
    }

    /// Today's workout, open on the bench: 135 lb or 60 kg, three sets of 10.
    func startToday() -> Workout? {
        open(at: now.addingTimeInterval(-40), benchLb: benchLb)
    }

    /// Today's workout, done.
    func finishToday() -> (Workout?, WorkoutResult?) {
        let workout = open(at: now.addingTimeInterval(-54 * 60), benchLb: benchLb)
        return (workout, logAll(of: workout, benchReps: 10))
    }

    /// Nil for a lifter who never rates a set: their practice names no effort.
    private var plannedRPE: Double? { athlete.effort == nil ? nil : 8 }

    private var benchLb: Double { unit == .pounds ? 135 : unit.toPounds(60) }

    private func open(at date: Date, benchLb: Double) -> Workout? {
        let today = Self.weekday(of: now)
        guard
            let day = ProgramBook(context: context).activeProgram()?.current?.plan.days
                .first(where: { $0.weekday == today })
        else { return nil }
        let log = WorkoutLog(context: context)
        let workout = log.start(day, for: athlete, at: date)
        for lift in workout.orderedExercises where lift.exerciseID == Self.mainLift {
            for set in lift.orderedSets { log.update(set, loadLb: benchLb, reps: 10) }
        }
        return workout
    }

    /// Logs every set at the effort planned; the lifts after the bench stop a
    /// rep short of the top of their range, so the bench is the one that goes up.
    @discardableResult
    private func logAll(of workout: Workout?, benchReps: Int) -> WorkoutResult? {
        guard let workout else { return nil }
        let log = WorkoutLog(context: context)
        for (position, lift) in workout.orderedExercises.enumerated() {
            for (index, set) in lift.orderedSets.enumerated() {
                let minute = Double(position * 10 + index * 3 + 2)
                set.reps = lift.exerciseID == Self.mainLift ? benchReps : lift.repsMax.map { Int($0) - 1 } ?? set.reps
                set.rpe = plannedRPE
                set.completedAt = workout.startedAt.addingTimeInterval(minute * 60)
            }
        }
        return log.finish(workout, at: workout.startedAt.addingTimeInterval(54 * 60))
    }

    private var program: ProgramSpec {
        let today = Self.weekday(of: now)
        let days = [("Bench", 0), ("Squat", 2), ("Deadlift", 4)].map { name, offset in
            ProgramDay(
                dayKey: PlanKeys.slug(name), name: name,
                weekday: Weekday.allCases[(today.number - 1 + offset) % 7],
                prescriptions: lifts(on: name))
        }
        return ProgramSpec(
            name: "Bench, squat, deadlift", goal: athlete.goal.rawValue, weeks: 8,
            days: days.sorted { ($0.weekday ?? .mon) < ($1.weekday ?? .mon) })
    }

    private func lifts(on day: String) -> [Prescription] {
        switch day {
        case "Bench":
            [
                lift(Self.mainLift, (135, 60), 8...10, rest: 180), lift("barbell-row", (115, 50), 8...10, rest: 150),
                lift("incline-dumbbell-bench-press", (40, 18), 8...10, rest: 150),
                lift("single-arm-cable-rear-delt-fly", (15, 7.5), 12...15, rest: 90),
                lift("triceps-bar-pushdown", (50, 22.5), 10...12, rest: 90),
            ]
        case "Squat":
            [
                lift("back-squat", (185, 85), 6...8, rest: 180),
                lift("romanian-deadlift", (155, 70), 8...10, rest: 150),
                lift("seated-leg-curl", (90, 40), 10...12, rest: 90),
            ]
        default:
            [
                lift("deadlift", (225, 100), 5...6, rest: 180), lift("overhead-press", (85, 37.5), 6...8, rest: 150),
                lift("dumbbell-curl", (25, 12), 10...12, rest: 90),
            ]
        }
    }

    /// Three sets, at RPE 8 for a lifter who rates them, from a round weight in either unit.
    private func lift(_ id: String, _ load: (lb: Double, kg: Double), _ reps: ClosedRange<Double>, rest: Int)
        -> Prescription
    {
        Prescription(
            slotKey: id == Self.mainLift ? Self.mainSlot : "", exerciseID: id, sets: 3,
            reps: WireRange(min: reps.lowerBound, max: reps.upperBound),
            target: .load(lb: unit == .pounds ? load.lb : unit.toPounds(load.kg)),
            rpe: plannedRPE.map { WireRange(min: $0, max: $0) }, restSeconds: rest)
    }

    static func weekday(of date: Date) -> Weekday {
        // Calendar's 1 is Sunday; the plan counts from Monday.
        let number = Calendar.current.component(.weekday, from: date)
        return Weekday.allCases[(number + 5) % 7]
    }
}

extension Athlete {
    /// The next weight up on a barbell.
    fileprivate var stepLb: Double { preferences?.stepBarbellLb ?? WeightUnit.current.standardSteps.barbell }
}
