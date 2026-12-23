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

    /// The lift that stands for the ask in pictures: its own, or one that suits it.
    var liftID: String {
        switch self {
        case .exercise(_, _, _, let exerciseID): exerciseID
        case .newProgram: "clean-and-jerk"
        case .session: "kettlebell-swing"
        case .program: "deadlift"
        case .day: "back-squat"
        case .checkIn: "barbell-row"
        }
    }

    /// The live workout's day, or one exercise in it, that day only.
    public static func workout(_ plan: WorkoutPlan, exerciseID: String?) -> AskTopic {
        guard let exerciseID else {
            return .day(date: plan.date, dayKey: plan.dayKey, programID: plan.programID, dayName: plan.dayName)
        }
        return .exercise(date: plan.date, dayKey: plan.dayKey, programID: plan.programID, exerciseID: exerciseID)
    }

    /// The sheet's large title.
    var title: String {
        switch self {
        case .newProgram: String(localized: "Have your AI build it")
        case .session: String(localized: "Plan today's workout")
        case .program: String(localized: "Change your program")
        case .day(let date, _, _, _):
            String(localized: "Change \(date.formatted(.dateTime.weekday(.wide)))'s workout")
        case .exercise(_, _, _, let exerciseID): String(localized: "Change \(Catalog.name(exerciseID))")
        case .checkIn(_, let week, _, _): String(localized: "Check in on week \(week)")
        }
    }

    /// What reaches the app at the end, for the last step.
    var arrives: (title: String, detail: String) {
        switch self {
        case .newProgram:
            (
                String(localized: "A draft shows up here"),
                String(localized: "Review the plan and edit anything. It starts once you accept.")
            )
        case .session:
            (
                String(localized: "Add the lifts it suggests"),
                String(localized: "Tap Add exercise for each. Each one pre-fills from your last workout.")
            )
        case .program:
            (
                String(localized: "The change shows up here"),
                String(localized: "See what changes from next week, then accept or reject.")
            )
        case .day, .exercise:
            (
                String(localized: "The change shows up here"),
                String(localized: "Accept it to change that day only. The rest of your program stays the same.")
            )
        case .checkIn:
            (
                String(localized: "Its take shows on the check-in"),
                String(localized: "Any change it suggests waits for you to review.")
            )
        }
    }

    /// The second step, before any AI is connected.
    var askStep: String {
        switch self {
        case .newProgram: String(localized: "Ask it for a program")
        case .session: String(localized: "Tell it how much time you have")
        case .program: String(localized: "Ask it to change your program")
        case .day, .exercise: String(localized: "Tell it what's going on")
        case .checkIn: String(localized: "Ask it how the week went")
        }
    }

    /// "Wednesday, Dec 16 (2026-12-16)": readable, and the date the tool takes.
    private static func when(_ date: Date) -> String {
        "\(date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())) (\(LocalDate.string(for: date)))"
    }

    /// The words typed into the chat.
    /// - Parameter ask: the lifter's goal, week and session length, for a new program.
    func prompt(_ ask: ProgramAsk) -> String {
        switch self {
        case .newProgram:
            return ask.prompt
        case .session(let date):
            return """
                Suggest a workout for me today, \(Self.when(date)), from my Topset history. Read get_athlete for \
                my constraints and equipment, get_training_summary for last_28_days, and get_readiness for 7 days \
                for my sleep and HRV if Topset has them.

                List 4 to 6 lifts by the names search_exercises gives, each as sets × rep range @ RPE with a \
                starting load from what I lifted last. Train what I've done least lately. I'll log it in Topset \
                as I go, so don't propose anything.

                Time I have, and how I feel:\u{20}
                """
        case .program(let programID):
            return """
                Change my Topset program from next week on. Read get_athlete, get_program with detail "full" \
                and get_training_summary for last_28_days. Use program_id \(programID).

                Propose it with propose_program_change against the version you read. Keep it to what I ask, with \
                exercise ids from search_exercises. If it's about one workout only, use \
                propose_session_adjustment instead. Explain it in a few lines and tell me to review it in the \
                Topset app.

                What I want to change:\u{20}
                """
        case .day(let date, let dayKey, let programID, let dayName):
            let day = LocalDate.string(for: date)
            return """
                Adjust my Topset workout on \(Self.when(date)), \(dayName), that day only. Read get_athlete, \
                get_program, and get_readiness for 7 days for my sleep and HRV if Topset has them.

                Then propose one dated change with propose_session_adjustment, date \(day), day_key \(dayKey), \
                program_id \(programID). Lighter is scale_load and change_sets with no slot_key, a rest day is \
                skip_day alone, another day that week is move_day. Use my words as the reason, and don't change \
                the program for one day. Tell me what you proposed in two lines, and to review it in the Topset app.

                What's going on:\u{20}
                """
        case .checkIn(let programID, let week, let from, let to):
            return Self.checkInPrompt(programID: programID, week: week, from: from, to: to)
        case .exercise(let date, let dayKey, let programID, let exerciseID):
            let day = LocalDate.string(for: date)
            return """
                Change \(Catalog.name(exerciseID)) (\(exerciseID)) in my Topset workout on \(Self.when(date)), that \
                day only. Read get_program with detail "full" for its slot_key, and get_exercise_progress for it.

                Propose it with propose_session_adjustment, date \(day), day_key \(dayKey), program_id \
                \(programID): set_load or scale_load for the weight, change_sets for sets, swap_exercise with an \
                id from search_exercises, or skip_exercise. Use my words as the reason. If I want it changed from \
                now on, use propose_program_change instead. Tell me what you proposed in two lines, and to review \
                it in the Topset app.

                What I want:\u{20}
                """
        }
    }

    /// The weekly check-in ask: the week's dates and program, what to read, and what to save.
    private static func checkInPrompt(programID: String, week: Int, from: Date, to: Date) -> String {
        """
        Check in on week \(week) of my Topset program, \(LocalDate.string(for: from)) to \
        \(LocalDate.string(for: to)). Use program_id \(programID). Read get_home_context for my block goals, \
        get_training_summary for that week and the block, and get_exercise_progress for each goal lift.

        Save your take with save_report for that week: a short paragraph, what needs a decision first, \
        and a line per goal lift. If a change would help a goal, propose at most 2 with \
        propose_program_change. Tell me to read it in the Topset app.

        Anything you should know about my week:\u{20}
        """
    }
}
