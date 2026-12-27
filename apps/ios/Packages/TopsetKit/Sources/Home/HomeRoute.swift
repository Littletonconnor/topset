import Contracts
import Store

/// Where Home asks to go. Features never import each other, so Home names a
/// destination and `AppFeature` decides what opens.
public enum HomeRoute: Equatable, Sendable {
    case startWorkout
    case programs
    /// Today's day from the active program, as much of it as the lifter has time or legs for.
    case startDay(ProgramDay, size: WorkoutSize = .init())
    /// A past workout's lifts again, at today's weights.
    case doAgain(workoutID: String, size: WorkoutSize = .init())
    /// An AI's draft, on its review screen.
    case review(proposalID: String)
    /// An exercise's history and chart.
    case exercise(id: String)
    /// An exercise's history opened on one day ("2026-12-14"), that day's sets first.
    case exerciseDay(id: String, day: String)
    /// Apple Health's permission sheet.
    case connectHealth
    /// Connect your AI's three screens.
    case connectAI
    /// The guide's practice pages.
    case practice
    /// What the lifter trains for and how long they have lifted.
    case aboutYou
    /// The lifter's own invite link, to send to a friend.
    case addFriends
    /// Bring workouts from another app.
    case importHistory
    /// The gym suggested weights snap to.
    case gym
    /// One of the AI's saved reports.
    case report(id: String)
    /// The History tab: every lift.
    case history
    /// History's calendar on this month, from the week, your month's challenge and the Days trained card.
    case calendar
    /// Track a run, a class or any other cardio.
    case trackRun
    /// Body weight, measurements and photos, from the Bodyweight widget.
    case body
    /// The running program's goals.
    case goals
    /// Which way body weight should go.
    case weight
    /// A lift that hurt, on its way back.
    case wayBack(exerciseID: String)
    /// The number of sets a muscle did best on, with how to go back to it.
    case ownSets(OwnSetsFind)
    /// Maxes that step up after the weeks they held for.
    case maxSteps(MaxSteps)
    /// The finished program again, from next Monday.
    case startAgain
    /// How a finished week of the running program went, on its page.
    case week(Int)
    /// The one thing holding the lifter back after last week, with its fix.
    case coach(WeeklyCheckIn)
    /// "What's next?", in the program's last week.
    case whatsNext(WeeklyCheckIn)
    /// What six weeks of extra sets did for a muscle, and what comes next.
    case bringUp(programID: String)
    /// The build-up to a max day: how it is going, and moving its day.
    case maxDay
    /// The attempts, on the day.
    case startMaxDay
    /// A finished month's or year's recap.
    case recap(RecapPeriod)
    /// A new lifter's first month: day 1 beside now.
    case firstMonth
    /// Yes to a reminder before the usual start on workout days.
    case remindMe
    /// A new program: found for the lifter, or asked of their AI.
    case newProgram(NewProgram)

    public enum NewProgram: Equatable, Sendable {
        /// Find my program: a few questions, then a ready-made one.
        case forMe
        case ask
    }
}
