import Contracts
import Foundation
import Training

/// How a review is worked out: the title, the days, the plan lines and the warnings.
extension PlanReview {
    /// The change as a title, verb first: "Add T-Bar Row on Squat day",
    /// "Train any 5 days a week", or "3 changes".
    public var title: String {
        if changeCount == 1, program.isEmpty, let day = days.first {
            let place = Self.dayName(day.title)
            if day.isNew { return "Add \(place) day" }
            if day.isRemoved { return "Remove \(place) day" }
            if let change = day.changes.first {
                let name = Catalog.name(change.exerciseID)
                switch change.kind {
                case .added: return "Add \(name) on \(place) day"
                case .removed: return "Remove \(name) from \(place) day"
                case .changed: return "Change \(name) on \(place) day"
                case .swapped:
                    let old = change.replacedExerciseID.map(Catalog.name) ?? "an exercise"
                    return "Swap \(old) for \(name) on \(place) day"
                }
            }
        }
        if changeCount == 1, let line = program.first {
            return line.headline
        }
        return changeCount == 1 ? "1 change" : "\(changeCount) changes"
    }

    /// "3 × 4–6 @ 8 · 2:30 rest", "5 × 3–5 · 245 lb".
    public static func detail(_ prescription: Prescription) -> String {
        var parts = [PlanText.setsAndReps(prescription)]
        switch prescription.target {
        case .rpe:
            if let rpe = PlanText.rpe(prescription.rpe) { parts[0] += " \(rpe)" }
        case .time, .distance:
            if let load = PlanText.load(prescription) { parts.append(load) }
        default:
            if let load = PlanText.load(prescription) { parts.append(load) }
        }
        if let rest = prescription.restSeconds { parts.append("\(PlanText.rest(rest)) rest") }
        return parts.joined(separator: " · ")
    }

    static func days(from old: ProgramSpec, to new: ProgramSpec, drafted: ProgramSpec?) -> [Day] {
        var days: [Day] = []
        let newKeys = Set(new.days.map(\.dayKey))
        for day in new.days {
            let was = old.days.first { $0.dayKey == day.dayKey }
            let draftDay = drafted?.days.first { $0.dayKey == day.dayKey }
            var changes: [Change] = []
            var unchanged = 0
            for slot in day.prescriptions {
                let before = was?.prescriptions.first { $0.slotKey == slot.slotKey }
                let author = drafted.map { _ in
                    draftDay?.prescriptions.first { $0.slotKey == slot.slotKey } == slot ? Change.Author.drafter : .you
                }
                guard let before else {
                    changes.append(
                        Change(
                            kind: .added, slotKey: slot.slotKey, exerciseID: slot.exerciseID, replacedExerciseID: nil,
                            before: nil, after: detail(slot), author: author))
                    continue
                }
                guard before != slot else {
                    unchanged += 1
                    continue
                }
                let swapped = before.exerciseID != slot.exerciseID
                changes.append(
                    Change(
                        kind: swapped ? .swapped : .changed, slotKey: slot.slotKey, exerciseID: slot.exerciseID,
                        replacedExerciseID: swapped ? before.exerciseID : nil, before: detail(before),
                        after: detail(slot), author: author))
            }
            let kept = Set(day.prescriptions.map(\.slotKey))
            for slot in was?.prescriptions ?? [] where !kept.contains(slot.slotKey) {
                let author = drafted.map { _ in
                    draftDay?.prescriptions.contains { $0.slotKey == slot.slotKey } == false
                        ? Change.Author.drafter : .you
                }
                changes.append(
                    Change(
                        kind: .removed, slotKey: slot.slotKey, exerciseID: slot.exerciseID, replacedExerciseID: nil,
                        before: nil, after: detail(slot), author: author))
            }
            let isNew = was == nil
            if isNew || !changes.isEmpty {
                days.append(
                    Day(
                        dayKey: day.dayKey, title: title(day), changes: changes,
                        unchanged: unchanged, isNew: isNew, isRemoved: false))
            }
        }
        for day in old.days where !newKeys.contains(day.dayKey) {
            days.append(
                Day(dayKey: day.dayKey, title: title(day), changes: [], unchanged: 0, isNew: false, isRemoved: true))
        }
        return days
    }

    static func lines(from old: ProgramSpec, to new: ProgramSpec) -> [Line] {
        var lines: [Line] = []
        if old.weeks != new.weeks {
            lines.append(
                Line(
                    label: "Length", before: "\(old.weeks) weeks", after: "\(new.weeks) weeks",
                    headline: "Make it \(new.weeks) weeks"))
        }
        if old.deload != new.deload {
            let after = PlanText.deload(new.deload)
            lines.append(
                Line(
                    label: "Deload", before: PlanText.deload(old.deload), after: after,
                    headline: new.deload?.weeks.isEmpty ?? true ? "Drop the deload" : "Deload in \(after.lowercased())")
            )
        }
        if old.progression != new.progression {
            lines.append(
                Line(
                    label: "Weights go up", before: PlanText.progression(old.progression),
                    after: PlanText.progression(new.progression), headline: headline(new.progression)))
        }
        if old.ramp != new.ramp {
            lines.append(
                Line(
                    label: "Each week", before: PlanText.ramp(old.ramp), after: PlanText.ramp(new.ramp),
                    headline: new.ramp ? "Build week to week" : "Keep each week the same"))
        }
        if old.schedule != new.schedule {
            lines.append(
                Line(
                    label: "When you train", before: PlanText.schedule(old.schedule, days: old.days.count),
                    after: PlanText.schedule(new.schedule, days: new.days.count),
                    headline: headline(new.schedule, days: new.days.count)))
        }
        return lines
    }

    /// "Train any 4 days a week", "Train any day, once a week", or "Train on set days".
    private static func headline(_ schedule: PlanSchedule, days: Int) -> String {
        guard schedule == .anyDays else { return "Train on set days" }
        return days == 1 ? "Train any day, once a week" : "Train any \(days) days a week"
    }

    /// "Add reps, then weight" for the rule a program switches to.
    private static func headline(_ rule: PlanProgression) -> String {
        switch rule {
        case .double: "Add reps, then weight"
        case .fixed: "Keep the same weights"
        case .ai: "Let your AI adjust weights"
        }
    }

    static func warnings(_ volume: [Volume]) -> [Warning] {
        var warnings: [Warning] = []
        for row in volume where row.after > row.range.upperBound && row.after > row.before {
            let band = "\(decimalText(row.range.lowerBound))–\(decimalText(row.range.upperBound))"
            warnings.append(
                Warning(
                    title: "\(row.name) goes to \(decimalText(row.after)) sets a week",
                    detail: "Most lifters grow best on \(band) hard sets a week for \(row.name.lowercased()). "
                        + "Past that, fatigue climbs faster than growth."))
        }
        for row in volume where row.after < row.range.lowerBound && row.before >= row.range.lowerBound {
            warnings.append(
                Warning(
                    title: "\(row.name) drops to \(decimalText(row.after)) sets a week",
                    detail:
                        "Under \(decimalText(row.range.lowerBound)) hard sets a week maintains \(row.name.lowercased()) "
                        + "more than it grows it."))
        }
        return warnings
    }

    static func title(_ day: ProgramDay) -> String {
        [day.weekday?.name, day.name].compactMap { $0 }.joined(separator: " · ")
    }

    /// "Squat" from "Monday · Squat".
    static func dayName(_ title: String) -> String {
        title.components(separatedBy: " · ").last ?? title
    }
}
