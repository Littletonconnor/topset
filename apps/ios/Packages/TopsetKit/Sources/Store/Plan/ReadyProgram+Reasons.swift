import Contracts
import Foundation
import Training

extension ReadyPrograms.Program {
    /// The checks it goes against by design, which its page doesn't ask the lifter to fix: fewer sets in a short
    /// week or short workouts, equipment they picked it for, days it has to fall on.
    public func onPurpose(days: Int) -> Set<ProgramFit.Check> {
        var checks: Set<ProgramFit.Check> = []
        if days <= 2 || goal == .general { checks.insert(.volume) }
        if kit != nil { checks.insert(.kit) }
        if weekdays != nil { checks.insert(.days) }
        return checks
    }
}

/// Why the program fits this lifter. Each line is checked against the plan as
/// it stands, so a swap or a short workout never leaves a claim that is no longer true.
extension ReadyProgram {
    public func reasons(for plan: ProgramSpec, input: Input) -> [ReadyPrograms.Reason] {
        var lines: [ReadyPrograms.Reason] = []
        if let volume = volumeReason(plan, input: input) { lines.append(volume) }
        // The program's own reasons describe its lifts and order as written.
        if input.focus.isEmpty {
            lines += program.reasons.prefix(lines.isEmpty ? 2 : 1)
        } else if let focus = focusReason(input) {
            lines.append(focus)
        }
        // Bringing up a muscle can add the very lift the words say is left for later.
        if input.focus.isEmpty, let later = program.versions.first(where: { $0.days.count == plan.days.count })?.later {
            lines.append(later)
        }
        if plan.days.count < min(Self.maxDays, input.weekdays.count) {
            lines.append(
                ReadyPrograms.Reason(
                    title: String(localized: "\(plan.days.count) days covers it"),
                    text: String(localized: "Your other days are for rest, when the muscle is built.")))
        }
        lines.append(placeReason(plan, input: input))
        return lines
    }

    /// "4 days a week · 6 weeks".
    public static func line(_ plan: ProgramSpec) -> String {
        String(localized: "\(plan.days.count) days a week · \(plan.weeks) weeks")
    }

    /// "Side delts come up": what the lifter asked to bring up, early in its workouts.
    private func focusReason(_ input: Input) -> ReadyPrograms.Reason? {
        let choices = BlockChoices(goal: program.goal, focus: input.focus, weekdays: input.weekdays)
        return choices.focusText.map { names in
            ReadyPrograms.Reason(
                title: String(localized: "Brings up \(names.lowercased())"),
                text: String(localized: "Trained early in the workout, while you are fresh."))
        }
    }

    /// Only when every muscle is in its range on a program that trains it that much.
    private func volumeReason(_ plan: ProgramSpec, input: Input) -> ReadyPrograms.Reason? {
        guard program.goal == .muscle, plan.days.count > 2 else { return nil }
        let days = plan.days.map { day in
            ReadyPrograms.Day(
                name: day.name,
                lifts: day.prescriptions.map {
                    ReadyPrograms.Lift(exercise: $0.exerciseID, sets: $0.sets, reps: Bounds(min: 0, max: 0))
                })
        }
        guard
            ReadyPrograms.inRange(
                days, goal: program.goal, experience: input.experience, exercise: { Catalog.exercise($0)?.input })
        else { return nil }
        let isNew = input.experience == .new
        return ReadyPrograms.Reason(
            title: isNew
                ? String(localized: "8 or more sets a week") : String(localized: "10 or more sets a week"),
            text: isNew
                ? String(localized: "For every big muscle. Plenty for a first program.")
                : String(localized: "For every big muscle. Enough to grow all of them at once."))
    }

    /// The gym, when it can load every lift, and about how long a workout takes.
    private func placeReason(_ plan: ProgramSpec, input: Input) -> ReadyPrograms.Reason {
        let minutes = plan.days.map { PlanText.minutes($0) }
        let low = minutes.min() ?? 0
        let high = minutes.max() ?? 0
        let span = low == high ? "\(low)" : "\(low)–\(high)"
        let loads = plan.days.flatMap(\.prescriptions).allSatisfy { slot in
            guard !input.removed.contains(slot.exerciseID) else { return false }
            return Catalog.exercise(slot.exerciseID).map { GymGear.missing($0.equipment, owned: input.kit).isEmpty }
                ?? false
        }
        guard let gym = input.gymName, loads else {
            return ReadyPrograms.Reason(
                title: String(localized: "\(span) minutes a workout"),
                text: String(localized: "Working sets and rest. Warm-up sets come on top."))
        }
        return ReadyPrograms.Reason(
            title: String(localized: "Every lift is in your gym"),
            text: String(localized: "\(gym), \(span) minutes a workout plus warm-ups."))
    }
}
