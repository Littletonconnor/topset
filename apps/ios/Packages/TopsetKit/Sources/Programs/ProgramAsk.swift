import Contracts
import Foundation
import Store
import Training

/// What Ask your AI tells the lifter's AI about a new program: their goal,
/// experience, training days and session length from setup and Settings, and
/// the weekly set range every muscle group has to reach, so the draft fits
/// their week and passes validate_program the first time. The ranges are
/// `PeriodVolume.groupTargets`, the same bands the review screen draws; the
/// rules beside them are the server's `topset://methodology`.
struct ProgramAsk: Hashable, Sendable {
    var experience: Experience
    /// The lifter has said how long they have lifted; until then the AI asks.
    var knowsExperience = true
    /// The lifter's own words: "bench 275 by summer".
    var goalNote: String?
    /// This block's goal, muscles to bring up, week, session, length and lifts.
    var block: BlockChoices

    var goal: Goal { block.goal }

    init(experience: Experience, goalNote: String? = nil, block: BlockChoices) {
        self.experience = experience
        self.goalNote = goalNote
        self.block = block
    }

    init(
        goal: Goal, experience: Experience, weekdays: [Weekday], sessionMinutes: Int? = nil, goalNote: String? = nil
    ) {
        self.init(
            experience: experience, goalNote: goalNote,
            block: BlockChoices(goal: goal, weekdays: weekdays, sessionMinutes: sessionMinutes))
    }

    /// The profile, with this block's choices when the form has them.
    init(athlete: Athlete?, block: BlockChoices? = nil) {
        self.init(
            experience: athlete?.experience ?? .intermediate, goalNote: athlete?.goalNote,
            block: block ?? BlockChoices(athlete: athlete))
        knowsExperience = athlete?.basicsAnswered ?? true
    }

    /// Weekly sets a muscle starts the block at: 8 new or for general
    /// fitness, 10 intermediate, 12 advanced.
    var startingSets: Int {
        if goal == .general { return 8 }
        return switch experience {
        case .new: 8
        case .intermediate: 10
        case .advanced: 12
        }
    }

    private var aim: String {
        switch goal {
        case .muscle: "to build muscle"
        case .strength: "to get stronger"
        case .general: "for general fitness"
        }
    }

    private var level: String {
        guard knowsExperience else { return "ask me how long I've been lifting first, and adjust" }
        return switch experience {
        case .new: "I'm new to lifting"
        case .intermediate: "I'm an intermediate lifter"
        case .advanced: "I'm an advanced lifter"
        }
    }

    /// "4 days a week on Monday, Tuesday, Thursday and Friday".
    private var week: String {
        let weekdays = block.weekdays
        guard !weekdays.isEmpty else { return "on the days a week my Topset profile sets" }
        let names = weekdays.map(\.name)
        let list =
            names.count == 1 ? names[0] : "\(names.dropLast().joined(separator: ", ")) and \(names[names.count - 1])"
        return weekdays.count == 1 ? "1 day a week on \(list)" : "\(weekdays.count) days a week on \(list)"
    }

    private var minutes: String {
        block.sessionMinutes.map { ", \($0) minutes a workout at most" } ?? ""
    }

    private var said: String {
        let note = goalNote?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return note.isEmpty ? "" : " In my words: \"\(note)\"."
    }

    private static func band(_ group: MuscleGroup) -> String {
        let bounds = PeriodVolume.groupTargets[group] ?? Bounds(min: 10, max: 20)
        return "\(Int(bounds.min))–\(Int(bounds.max))"
    }

    /// The weekly ranges, a line a kind of group, from the bands validate_program checks.
    static var ranges: String {
        """
        - Chest, back, quads and hamstrings \(band(.chest)) each.
        - Shoulders \(band(.shoulders)): side and rear delts 8 or more each, from raises and rear-delt work, \
        not more pressing.
        - Arms \(band(.arms)): biceps and triceps 8 or more each.
        - Calves \(band(.calves)). Glutes and core need no direct work.
        """
    }

    /// "Bring up chest and side delts: …", or nothing.
    private var focusLine: String {
        guard let names = block.focusText else { return "" }
        return "\n\nBring up \(names.lowercased()): put them first in their workouts and give them "
            + "\(BlockChoices.focusSets) more sets a week than the rest, within 20."
    }

    private var liftsLine: String {
        switch block.exercises {
        case .keep: "keep the main lifts I've been progressing on"
        case .fresh: "a fresh set of exercises, keeping only what my constraints need"
        }
    }

    private var strengthLine: String {
        goal == .strength
            ? "\nMain barbell lifts 4–6 reps, about 5 hard sets a week each; add a day before adding sets." : ""
    }

    /// The words typed into the chat for a new program.
    var prompt: String {
        """
        Build me a new Topset program \(aim): \(week)\(minutes). \(block.weeks) weeks, \
        \(block.buildWeeks) that build and then a deload week.\(said)\(focusLine)

        Read get_athlete and respect every constraint and piece of equipment, then get_program and \
        get_training_summary for last_28_days so it starts from where I am, and topset://methodology.

        Weekly hard sets, a helper set counting half, as validate_program counts them:
        \(Self.ranges)
        Start each muscle near \(startingSets) (\(level)), never over 20, at most 10 for one muscle in a \
        workout, each muscle on 2 days or more.

        Reps: barbell compounds 6–10, other compounds 8–12, isolation 10–15, raises and calves 12–20. \
        RPE 7 on compounds and 8 on isolation in week 1, with ramp on. Compounds first, lifts that load the \
        muscle long, and \(liftsLine).\(strengthLine)

        Run validate_program until it's valid, then send it with propose_program. Explain it in a few lines \
        and tell me to review it in the Topset app.

        Anything else:\u{20}
        """
    }
}
