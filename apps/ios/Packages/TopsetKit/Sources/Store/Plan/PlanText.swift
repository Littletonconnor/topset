import Contracts
import Foundation
import Training

/// How plans read in Topset's voice: "3 × 6–8 · 185 lb", "2:30",
/// "5 exercises · 15 sets · ~55 min". Pounds only.
public enum PlanText {
    /// "2:30"; "45 s" under a minute.
    public static func rest(_ seconds: Int) -> String {
        guard seconds >= 60 else { return "\(seconds) s" }
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }

    /// "3 × 6–8", "3 × 45 s" or "3 × 30 s–1:00" for timed work, "3 × 500 m"
    /// for a distance, "3 × 8+" when the last set is AMRAP.
    public static func setsAndReps(_ prescription: Prescription) -> String {
        switch prescription.target {
        case .time(let seconds, let maxSeconds, _):
            let top = maxSeconds.flatMap { $0 > seconds ? "–\(rest($0))" : nil } ?? ""
            return "\(prescription.sets) × \(rest(seconds))\(top)"
        case .distance(let meters, let maxMeters, _, _):
            let low = DistanceUnit.metres.text(meters)
            guard let maxMeters, maxMeters > meters else { return "\(prescription.sets) × \(low)" }
            return "\(prescription.sets) × \(low.dropLast(2))–\(DistanceUnit.metres.text(maxMeters))"
        case .load, .percentOfE1RM, .rpe, .bodyweight, .assisted:
            break
        }
        let reps = prescription.reps.map { Bounds(min: $0.min, max: $0.max) }
        let text = StartingPlan.display(sets: prescription.sets, reps: reps)
        return prescription.amrapLast ? text + "+" : text
    }

    /// "185 lb", "BW + 25 lb", "RPE 8", "75% of est. max", or nil when there is nothing to say.
    public static func load(_ prescription: Prescription) -> String? {
        switch prescription.target {
        case .load(let lb): "\(loadLabel(lb))"
        case .bodyweight(let added): added.map { "BW + \(loadLabel($0))" } ?? "BW"
        case .percentOfE1RM(let pct): "\(decimalText(pct))% of est. max"
        case .rpe: prescription.rpe.map { "RPE \(decimalText($0.max))" }
        case .time(_, _, let load), .distance(_, _, let load, _): load.map { loadLabel($0) }
        case .assisted(let help): "−\(loadLabel(help)) help"
        }
    }

    /// Where an exercise's first workout starts, as a review lists it:
    /// "185 lb" from the lifter's own sets when there are some, else the
    /// plan's load; "BW + 25 lb"; "@ 8" when the lifter picks a weight that
    /// lands that RPE; a weighted hold's or carry's load; nil for an unloaded
    /// hold or when nothing is set.
    /// - Parameter lastLb: the next load the lifter's history gives, which a
    ///   workout pre-fills before the plan's own.
    public static func start(_ prescription: Prescription, lastLb: Double?) -> String? {
        switch prescription.target {
        case .time, .distance, .bodyweight, .assisted: return load(prescription)
        case .load, .percentOfE1RM, .rpe:
            if let lb = lastLb ?? prescription.target.loadLb { return "\(loadLabel(lb))" }
            return rpe(prescription.rpe)
        }
    }

    /// "3 × 6–8 · 185 lb", "3 × 10–12 · 50 lb · rest-pause ×2".
    public static func line(_ prescription: Prescription) -> String {
        [setsAndReps(prescription), load(prescription), backOffs(prescription), style(prescription)].compactMap { $0 }
            .joined(separator: " · ")
    }

    /// "back-offs 10% lighter", for a top set with back-offs.
    static func backOffs(_ prescription: Prescription) -> String? {
        guard prescription.scheme == .topBackoff, let pct = prescription.backoffPct else { return nil }
        return String(localized: "back-offs \(pct)% lighter")
    }

    /// "@ 8" or "@ 7–8".
    public static func rpe(_ range: WireRange?) -> String? {
        guard let range else { return nil }
        let text =
            range.min == range.max ? decimalText(range.max) : "\(decimalText(range.min))–\(decimalText(range.max))"
        return "@ \(text)"
    }

    /// Working sets in a day.
    public static func sets(in day: ProgramDay) -> Int {
        day.prescriptions.reduce(0) { $0 + $1.sets }
    }

    /// About how long a day takes: 45 s a set plus its rest, to the nearest 5 minutes.
    public static func minutes(_ day: ProgramDay, defaultRest: (String) -> Int = { _ in 120 }) -> Int {
        let seconds = day.prescriptions.reduce(0) { total, prescription in
            total + prescription.sets * (45 + (prescription.restSeconds ?? defaultRest(prescription.exerciseID)))
        }
        return max(5, Int((Double(seconds) / 300).rounded()) * 5)
    }

    /// "5 exercises · 15 sets · ~55 min".
    public static func summary(_ day: ProgramDay, defaultRest: (String) -> Int = { _ in 120 }) -> String {
        let count = day.prescriptions.count
        let exercises = count == 1 ? "1 exercise" : "\(count) exercises"
        return "\(exercises) · \(sets(in: day)) sets · ~\(minutes(day, defaultRest: defaultRest)) min"
    }

    /// "Weeks 3–8", or "Week 8" for one week.
    public static func weeks(from first: Int, to last: Int) -> String {
        first >= last ? "Week \(last)" : "Weeks \(first)–\(last)"
    }

    /// "Double progression", "Fixed", "Your AI adjusts".
    public static func progression(_ rule: PlanProgression) -> String {
        switch rule {
        case .double: "Double progression"
        case .fixed: "Fixed"
        case .ai: "Your AI adjusts"
        }
    }

    /// "Builds week to week" for a ramping program, "Same each week" otherwise.
    public static func ramp(_ ramp: Bool) -> String {
        ramp ? "Builds week to week" : "Same each week"
    }

    /// "Set days", or "Any days · 4 a week": the days in order on whichever days you train.
    public static func schedule(_ schedule: PlanSchedule, days: Int) -> String {
        schedule == .anyDays ? "Any days · \(days) a week" : "Set days"
    }

    /// "Week 6", "Weeks 4 and 8", or "None".
    public static func deload(_ deload: PlanDeload?) -> String {
        guard let weeks = deload?.weeks.sorted(), !weeks.isEmpty else { return "When lifts stall" }
        if weeks.count == 1 { return "Week \(weeks[0])" }
        let head = weeks.dropLast().map(String.init).joined(separator: ", ")
        return "Weeks \(head) and \(weeks[weeks.count - 1])"
    }

    /// "from week 3, Monday, Dec 14", or "from week 3" when the date is unknown.
    public static func starts(week: Int, on date: Date?) -> String {
        guard let date else { return "from week \(week)" }
        return "from week \(week), \(date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))"
    }

    /// "starting Monday, Feb 1".
    public static func starts(on date: Date) -> String {
        "starting \(date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))"
    }
}
