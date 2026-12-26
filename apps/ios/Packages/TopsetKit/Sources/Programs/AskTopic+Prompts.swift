import Contracts
import Foundation
import Store

/// The words each topic types into the chat.
extension AskTopic {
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
        case .coachProgram:
            return Self.coachProgramPrompt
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

    /// The ask to write a coach's program into Topset as the coach did, ending where the lifter pastes it.
    private static let coachProgramPrompt = """
        Bring my coach's program into Topset, as my coach wrote it. I'll paste it below or attach a photo.

        Read every day, lift, set, rep and note, and what changes from week to week. Ask me once about any line \
        you can't read and anything missing, such as how many weeks it runs or the max its percents are of. \
        Don't guess a number.

        Read get_athlete, then look up every lift in one search_exercises call with names. Keep the lifts, order, \
        sets, reps and effort. Put weeks that differ in by_week, and tempo and cues in note. Leave cardio out.

        Check it with validate_program and send it with propose_program, both with as_written true. Then tell me \
        what you changed or left out, and to review it in the Topset app.

        The program:\u{20}
        """

    /// The ask about a finished week: the week's dates and program, what to read, and what to save.
    private static func checkInPrompt(programID: String, week: Int, from: Date, to: Date) -> String {
        """
        How did week \(week) of my Topset program go, \(LocalDate.string(for: from)) to \
        \(LocalDate.string(for: to))? Use program_id \(programID). Read get_home_context for my goals, \
        get_training_summary for that week and this_block, and get_exercise_progress for each goal lift.

        Save your take with save_report for that week: a short paragraph, what needs a decision first, \
        and a line per goal lift. If a change would help a goal, propose at most 2 with \
        propose_program_change. Tell me to read it in the Topset app.

        Anything you should know about my week:\u{20}
        """
    }
}
