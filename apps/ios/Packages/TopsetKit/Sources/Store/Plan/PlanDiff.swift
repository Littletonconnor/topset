import Contracts
import Foundation

/// What changed between two plans, as the review screens list it. The items
/// use the same shape as the server's diff of an AI proposal, so one list
/// draws both.
public enum PlanDiff {
    /// - Parameter exerciseName: "barbell-bench-press" → "Bench Press".
    public static func items(
        from old: ProgramSpec, to new: ProgramSpec, exerciseName: (String) -> String
    ) -> [DiffItem] {
        var items: [DiffItem] = []
        if old.name != new.name {
            items.append(DiffItem(kind: .dayUpdated, location: "Program", from: old.name, to: new.name))
        }
        if old.weeks != new.weeks {
            items.append(
                DiffItem(kind: .weeksChanged, location: "Program", from: "\(old.weeks) weeks", to: "\(new.weeks) weeks")
            )
        }
        if old.deload != new.deload {
            items.append(
                DiffItem(
                    kind: .deloadChanged, location: "Program", from: PlanText.deload(old.deload),
                    to: PlanText.deload(new.deload)))
        }
        if old.progression != new.progression {
            items.append(
                DiffItem(
                    kind: .progressionChanged, location: "How weights go up",
                    from: PlanText.progression(old.progression), to: PlanText.progression(new.progression)))
        }
        if old.ramp != new.ramp {
            items.append(
                DiffItem(
                    kind: .progressionChanged, location: "How weights go up", from: PlanText.ramp(old.ramp),
                    to: PlanText.ramp(new.ramp)))
        }
        if old.schedule != new.schedule {
            items.append(
                DiffItem(
                    kind: .scheduleChanged, location: "When you train",
                    from: PlanText.schedule(old.schedule, days: old.days.count),
                    to: PlanText.schedule(new.schedule, days: new.days.count)))
        }
        // Switching to any days clears every weekday: that is the one change, not one per day.
        let weekdaysCleared = old.schedule != new.schedule && new.schedule == .anyDays
        let newKeys = Set(new.days.map(\.dayKey))
        for day in old.days where !newKeys.contains(day.dayKey) {
            items.append(DiffItem(kind: .dayRemoved, location: day.name, from: day.name, to: nil))
        }
        for day in new.days {
            guard let before = old.days.first(where: { $0.dayKey == day.dayKey }) else {
                items.append(DiffItem(kind: .dayAdded, location: day.name, from: nil, to: day.name))
                continue
            }
            var was = before
            if weekdaysCleared { was.weekday = nil }
            items += dayItems(from: was, to: day, exerciseName: exerciseName)
        }
        return items
    }

    /// How many things the lifter changed: "3 changes".
    public static func count(from old: ProgramSpec, to new: ProgramSpec) -> Int {
        items(from: old, to: new, exerciseName: { $0 }).count
    }

    /// One line for the change log: "Added Lateral Raise to Push A", or
    /// "3 changes to Push A and Legs A".
    public static func sentence(_ items: [DiffItem]) -> String {
        guard items.count == 1, let item = items.first else {
            let places = items.map(\.location).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
            let count = "\(items.count) changes"
            guard !places.isEmpty, places.count <= 2 else { return count }
            return "\(count) to \(places.joined(separator: " and "))"
        }
        let from = item.from.map(name) ?? ""
        let to = item.to.map(name) ?? ""
        switch item.kind {
        case .added: return "Added \(to) to \(item.location)"
        case .removed: return "Removed \(from) from \(item.location)"
        case .swapped: return "Swapped \(from) for \(to) in \(item.location)"
        case .updated, .sets, .load: return "Changed \(to) in \(item.location)"
        case .reordered: return "New order for \(item.location)"
        case .skipped: return "Skipped \(from)"
        case .dayAdded: return "Added \(to)"
        case .dayRemoved: return "Removed \(from)"
        case .dayUpdated: return "Changed \(item.location)"
        case .weeksChanged: return "Length: \(to)"
        case .deloadChanged: return "Deload: \(to)"
        case .progressionChanged: return "Weights: \(to)"
        case .scheduleChanged: return "When you train: \(to)"
        }
    }

    /// "Bench Press" from "Bench Press · 3 × 6–8 · 185 lb".
    private static func name(_ text: String) -> String {
        text.components(separatedBy: " · ").first ?? text
    }

    private static func dayItems(from old: ProgramDay, to new: ProgramDay, exerciseName: (String) -> String)
        -> [DiffItem]
    {
        var items: [DiffItem] = []
        if old.name != new.name || old.weekday != new.weekday {
            items.append(
                DiffItem(
                    kind: .dayUpdated, location: new.name, from: dayText(old), to: dayText(new)))
        }
        func describe(_ prescription: Prescription) -> String {
            ([exerciseName(prescription.exerciseID), PlanText.line(prescription)] + PlanText.weekLines(prescription))
                .joined(separator: " · ")
        }
        let newSlots = Set(new.prescriptions.map(\.slotKey))
        for slot in old.prescriptions where !newSlots.contains(slot.slotKey) {
            items.append(
                DiffItem(kind: .removed, location: new.name, slotKey: slot.slotKey, from: describe(slot), to: nil))
        }
        for slot in new.prescriptions {
            guard let before = old.prescriptions.first(where: { $0.slotKey == slot.slotKey }) else {
                items.append(
                    DiffItem(kind: .added, location: new.name, slotKey: slot.slotKey, from: nil, to: describe(slot)))
                continue
            }
            guard before != slot else { continue }
            let kind: DiffItem.Kind = before.exerciseID == slot.exerciseID ? .updated : .swapped
            items.append(
                DiffItem(
                    kind: kind, location: new.name, slotKey: slot.slotKey, from: describe(before), to: describe(slot))
            )
        }
        let kept = old.prescriptions.map(\.slotKey).filter(newSlots.contains)
        let keptNow = new.prescriptions.map(\.slotKey).filter { key in old.prescriptions.contains { $0.slotKey == key }
        }
        if kept != keptNow {
            items.append(DiffItem(kind: .reordered, location: new.name, from: nil, to: "New order"))
        }
        return items
    }

    private static func dayText(_ day: ProgramDay) -> String {
        [day.weekday?.short, day.name].compactMap { $0 }.joined(separator: " · ")
    }
}
