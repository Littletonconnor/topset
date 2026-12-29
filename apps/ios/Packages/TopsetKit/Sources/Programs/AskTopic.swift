import Contracts
import Foundation
import Store

/// What Ask your AI is about: a new program, a session for a workout started
/// without a program day, or a change to the running one at one of three scopes. The prompt names the tool that fits and the ids the
/// AI passes back, the same words as the server's `adjust_today`,
/// `change_exercise` and `change_program` prompts, and ends where the lifter
/// types what's going on. It is typed into the chat, never sent.
public enum AskTopic: Hashable, Identifiable {
    case newProgram
    /// A program someone else wrote, pasted into the chat or attached as a photo.
    case coachProgram
    /// A workout started without a program day: the AI suggests its lifts in the chat.
    case session(date: Date)
    /// The program from next week on.
    case program(programID: String)
    /// One dated session, that day only.
    case day(date: Date, dayKey: String, programID: String, dayName: String)
    /// One exercise in one dated session, that day only.
    case exercise(date: Date, dayKey: String, programID: String, exerciseID: String)
    /// A week's check-in: the AI's take, saved to Topset, and at most two changes.
    case checkIn(programID: String, week: Int, from: Date, to: Date)

    public var id: Self { self }

    /// The lift that stands for the ask when there is no program to show: its own, or one that suits it.
    var liftID: String {
        switch self {
        case .exercise(_, _, _, let exerciseID): exerciseID
        case .newProgram: "clean-and-jerk"
        case .coachProgram: "barbell-bench-press"
        case .session: "kettlebell-swing"
        case .program: "deadlift"
        case .day: "back-squat"
        case .checkIn: "barbell-row"
        }
    }

    /// The program behind the ask, when there is one.
    var programID: String? {
        switch self {
        case .newProgram, .coachProgram, .session: nil
        case .program(let id), .day(_, _, let id, _), .exercise(_, _, let id, _), .checkIn(let id, _, _, _): id
        }
    }

    /// The live workout's day, or one exercise in it, that day only.
    public static func workout(_ plan: WorkoutPlan, exerciseID: String?) -> AskTopic {
        guard let exerciseID else {
            return .day(date: plan.date, dayKey: plan.dayKey, programID: plan.programID, dayName: plan.dayName)
        }
        return .exercise(date: plan.date, dayKey: plan.dayKey, programID: plan.programID, exerciseID: exerciseID)
    }

    /// The sheet's one big line.
    var title: String {
        switch self {
        case .newProgram: String(localized: "Have your AI build it")
        case .coachProgram: String(localized: "Bring in a coach's program")
        case .session: String(localized: "Plan today's workout")
        case .program: String(localized: "Change your program")
        case .day(let date, _, _, _):
            String(localized: "Change \(Self.dayName(date))'s workout")
        case .exercise(_, _, _, let exerciseID): String(localized: "Change \(Catalog.name(exerciseID))")
        case .checkIn(_, let week, _, _): String(localized: "Ask how week \(week) went")
        }
    }
}
