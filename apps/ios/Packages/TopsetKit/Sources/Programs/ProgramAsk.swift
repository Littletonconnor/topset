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
    var goal: Goal
    var experience: Experience
    /// Empty when setup left the days out.
    var weekdays: [Weekday]
    /// Nil when setup left it out.
    var sessionMinutes: Int?
    /// The lifter's own words: "bench 275 by summer".
    var goalNote: String?

    init(
        goal: Goal, experience: Experience, weekdays: [Weekday], sessionMinutes: Int? = nil, goalNote: String? = nil
    ) {
        self.goal = goal
        self.experience = experience
        self.weekdays = weekdays.sorted()
        self.sessionMinutes = sessionMinutes
        self.goalNote = goalNote
    }

    init(athlete: Athlete?) {
        self.init(
            goal: athlete?.goal ?? .general, experience: athlete?.experience ?? .intermediate,
            weekdays: athlete?.trainingDays ?? [], sessionMinutes: athlete?.sessionMinutes,
            goalNote: athlete?.goalNote)
    }

    /// Weeks that build before the deload week, as Build it for me plans.
    static let buildWeeks = ProgramBuilder.buildWeeks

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
        switch experience {
        case .new: "new to lifting"
        case .intermediate: "an intermediate lifter"
        case .advanced: "an advanced lifter"
        }
    }

    /// "4 days a week on Monday, Tuesday, Thursday and Friday".
    private var week: String {
        guard !weekdays.isEmpty else { return "on the days a week my Topset profile sets" }
        let names = weekdays.map(\.name)
        let list =
            names.count == 1 ? names[0] : "\(names.dropLast().joined(separator: ", ")) and \(names[names.count - 1])"
        return weekdays.count == 1 ? "1 day a week on \(list)" : "\(weekdays.count) days a week on \(list)"
    }

    private var minutes: String {
        sessionMinutes.map { ", \($0) minutes a session at most" } ?? ""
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

    private var strengthLine: String {
        goal == .strength
            ? "\nMain barbell lifts 4–6 reps, about 5 hard sets a week each; add a day before adding sets." : ""
    }

    /// The words typed into the chat for a new program.
    var prompt: String {
        """
        Build me a new Topset program \(aim): \(week)\(minutes). \(Self.buildWeeks + 1) weeks, \
        \(Self.buildWeeks) that build and then a deload week.\(said)

        Read get_athlete and respect every constraint and piece of equipment, then get_program and \
        get_training_summary for last_28_days so it starts from where I am, and topset://methodology.

        Weekly hard sets, a helper set counting half, as validate_program counts them:
        \(Self.ranges)
        Start each muscle near \(startingSets) (I'm \(level)), never over 20, at most 10 for one muscle in a \
        session, each muscle on 2 days or more.

        Reps: barbell compounds 6–10, other compounds 8–12, isolation 10–15, raises and calves 12–20. \
        RPE 7 on compounds and 8 on isolation in week 1, with ramp on. Compounds first, lifts that load the \
        muscle long, and keep the main lifts I've been progressing on.\(strengthLine)

        Run validate_program until it's valid, then send it with propose_program. Explain it in a few lines \
        and tell me to review it in the Topset app.

        Anything else:\u{20}
        """
    }
}
