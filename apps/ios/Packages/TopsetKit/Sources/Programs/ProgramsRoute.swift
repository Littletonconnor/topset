import Contracts
import Foundation
import Store
import Training

/// Where Programs asks to go. Features never import each other, so Programs
/// names a destination and `AppFeature` decides what opens.
public enum ProgramsRoute: Equatable, Sendable {
    /// An AI's draft, on its review screen.
    case review(proposalID: String)
    /// An exercise's history and chart.
    case exercise(id: String)
    /// Sign in, from Train with a friend before there is an account.
    case signIn
    /// Send what just changed now: a friend may be about to open the program's link.
    case sendNow
    /// Connect an AI, from Ask your AI before one is connected.
    case connectAI
    /// Start a workout from a program day.
    case startDay(ProgramDay)
    /// How a week went, on its own page, with what's next in the program's last week.
    case week(WeeklyCheckIn)
    /// Bring up a muscle in this program, or see how it is going.
    case bringUp(programID: String)
    /// Six weeks to a day that tests the big lifts: set one up, or see how it is going.
    case maxDay
    /// Start a workout with nothing in it yet.
    case startWorkout
    /// Type a HIIT workout's moves, then do them in rounds.
    case hiit
    /// Start this kind of cardio now, from its picture on the Train tab.
    case startCardio(CardioActivity)
    /// Every kind of cardio, to start or to log one already done.
    case trackRun
}
