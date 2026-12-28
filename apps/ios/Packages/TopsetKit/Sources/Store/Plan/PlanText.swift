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
        if prescription.isSetBySet { return each(prescription.doses, pastReps: prescription.amrapLast) }
        let reps = prescription.reps.map { Bounds(min: $0.min, max: $0.max) }
        let text = StartingPlan.display(sets: prescription.sets, reps: reps)
        return prescription.amrapLast ? text + "+" : text
    }

    /// "200 × 5, 235 × 5, 265 × 5+", or "65% × 5, 75% × 5, 85% × 5+": sets that each have their own weight.
    static func each(_ sets: [BySet.Dose], pastReps: Bool) -> String {
        sets.enumerated().map { index, set in
            let weight = set.pct.map { "\(decimalText($0))%" } ?? loadText(set.loadLb ?? 0)
            let reps = "\(StartingPlan.range(set.reps))\(pastReps && index == sets.count - 1 ? "+" : "")"
            return "\(weight) × \(reps)"
        }
        .joined(separator: ", ")
    }

    /// "3 × 6–8 @ 8", or "3 × 6–8, 2 left" in a lifter's first year.
    public static func work(_ prescription: Prescription, effort: EffortScale = .current) -> String {
        let target = prescription.rpe.map { effort.after(Bounds(min: $0.min, max: $0.max)) } ?? ""
        return setsAndReps(prescription) + target
    }

    /// "185 lb", "BW + 25 lb", "RPE 8", "85% of 315", or nil when there is nothing to
    /// say: a lift done set by set already says each weight, so only its max is left.
    public static func load(_ prescription: Prescription, effort: EffortScale = .current) -> String? {
        guard prescription.isSetBySet else { return heaviest(prescription, effort: effort) }
        return prescription.target.percent?.maxLb.map { String(localized: "max \(loadLabel($0))") }
    }

    /// `load`, by the heaviest set of a lift done set by set.
    public static func heaviest(_ prescription: Prescription, effort: EffortScale = .current) -> String? {
        switch prescription.target {
        case .load(let lb): weight(lb, on: prescription.exerciseID)
        case .bodyweight(let added): added.flatMap { $0 > 0 ? "BW + \(loadLabel($0))" : nil } ?? "BW"
        case .percentOfE1RM(let pct, let max):
            max.map { MaxText.percent(pct, of: $0) } ?? String(localized: "\(decimalText(pct))% of your max")
        case .rpe: prescription.rpe.map { effort.rated($0.max) }
        case .time(_, _, let load), .distance(_, _, let load, _): load.map { loadLabel($0) }
        case .assisted(let help): "−\(loadLabel(help)) help"
        }
    }

    /// "185 lb", or "BW" for a pull-up with nothing added, whose next load is 0.
    private static func weight(_ lb: Double, on exerciseID: String) -> String {
        lb <= 0 && Catalog.exercise(exerciseID)?.loadingType == .bodyweight ? "BW" : loadLabel(lb)
    }

    /// Where an exercise's first workout starts, as a review lists it:
    /// "185 lb" from the lifter's own sets when there are some, else the
    /// plan's load; "BW + 25 lb"; "@ 8" or "2 left" when the lifter picks a
    /// weight that lands that effort; a weighted hold's or carry's load; nil for an unloaded
    /// hold or when nothing is set.
    /// - Parameter lastLb: the next load the lifter's history gives, which a
    ///   workout pre-fills before the plan's own.
    public static func start(_ prescription: Prescription, lastLb: Double?, effort: EffortScale = .current) -> String? {
        // A percent is worked out from the max, never from the last workout.
        if prescription.target.percent != nil { return load(prescription) }
        if prescription.isSetBySet { return nil }
        if let weight = startWeight(prescription, lastLb: lastLb) { return weight }
        switch prescription.target {
        case .time, .distance, .bodyweight, .assisted: return nil
        case .load, .percentOfE1RM, .rpe:
            return prescription.rpe.map {
                let target = Bounds(min: $0.min, max: $0.max)
                return effort == .rpe ? String(effort.after(target).dropFirst()) : effort.range(target)
            }
        }
    }

    /// The weight alone, as above; nil when the lifter picks it by effort, or when each set says its own.
    public static func startWeight(_ prescription: Prescription, lastLb: Double?) -> String? {
        guard !prescription.isSetBySet else { return nil }
        switch prescription.target {
        case .time, .distance, .bodyweight, .assisted: return load(prescription)
        case .load, .percentOfE1RM, .rpe:
            return (lastLb ?? prescription.target.loadLb).map { weight($0, on: prescription.exerciseID) }
        }
    }

    /// "3 × 6–8 · 185 lb", "3 × 10–12 · 50 lb · rest-pause ×2".
    public static func line(_ prescription: Prescription) -> String {
        [setsAndReps(prescription), load(prescription), backOffs(prescription), style(prescription)].compactMap { $0 }
            .joined(separator: " · ")
    }

    /// "back-offs 165 lb", for a top set with back-offs; "back-offs 10% lighter" with no weight yet.
    static func backOffs(_ prescription: Prescription) -> String? {
        guard prescription.scheme == .topBackoff, let pct = prescription.backoffPct else { return nil }
        let weights = LighterWeights(topLb: prescription.target.loadLb, exerciseID: prescription.exerciseID)
        return String(localized: "back-offs \(weights.backOff(pct) ?? LighterWeights.share(pct))")
    }

    /// Working sets in a day.
    public static func sets(in day: ProgramDay) -> Int {
        day.prescriptions.reduce(0) { $0 + $1.sets }
    }

    /// About how long a day takes: 45 s a set plus its rest, to the nearest 5 minutes.
    public static func minutes(_ day: ProgramDay) -> Int {
        max(5, Int((Double(seconds(day)) / 300).rounded()) * 5)
    }

    /// About how long a day takes in seconds, before rounding, to compare two days by.
    static func seconds(_ day: ProgramDay) -> Int {
        day.prescriptions.reduce(0) { $0 + $1.sets * setSeconds($1.exerciseID, rest: $1.restSeconds) }
    }

    /// One set and the rest after it: the lift's own, or the lifter's setting.
    static func setSeconds(_ exerciseID: String, rest: Int?) -> Int {
        45 + (rest ?? Catalog.defaultRest(exerciseID))
    }

    /// "5 exercises · 15 sets · ~55 min".
    public static func summary(_ day: ProgramDay) -> String {
        "\(contents(day)) · \(duration(day))"
    }

    /// "5 exercises · 15 sets".
    public static func contents(_ day: ProgramDay) -> String {
        let count = day.prescriptions.count
        let exercises = count == 1 ? "1 exercise" : "\(count) exercises"
        return "\(exercises) · \(sets(in: day)) sets"
    }

    /// "~55 min".
    public static func duration(_ day: ProgramDay) -> String {
        "~\(minutes(day)) min"
    }

    /// "Weeks 3–8", or "Week 8" for one week.
    public static func weeks(from first: Int, to last: Int) -> String {
        first >= last ? "Week \(last)" : "Weeks \(first)–\(last)"
    }

    /// "Add reps, then weight", "Fixed", "Your AI adjusts".
    public static func progression(_ rule: PlanProgression) -> String {
        switch rule {
        case .double: "Add reps, then weight"
        case .fixed: "Fixed"
        case .ai: "Your AI adjusts"
        }
    }

    /// "8 weeks, lighter in week 6, Topset raises the weights": the length, the
    /// deload and the progression in one line, with "effort builds" when it does.
    public static func shape(_ plan: ProgramSpec) -> String {
        let length = plan.weeks == 1 ? "1 week" : "\(plan.weeks) weeks"
        let weeks = plan.deload?.weeks ?? []
        let lighter =
            weeks.isEmpty
            ? "lighter when lifts stall"
            : "lighter in \(deload(plan.deload).prefix(1).lowercased() + deload(plan.deload).dropFirst())"
        let weights =
            switch plan.progression {
            case .double: "Topset raises the weights"
            case .fixed: "weights stay where you set them"
            case .ai: "your AI raises the weights"
            }
        return ([length, lighter] + (plan.ramp ? ["effort builds each week"] : []) + [weights])
            .joined(separator: ", ")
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

extension PlanText {
    /// "Back Squat 4 × 6–8": the lift a week opens with, which says what a phase is for.
    public static func lead(_ days: [ProgramDay]) -> String? {
        days.lazy.flatMap(\.prescriptions).first.map { "\(Catalog.name($0.exerciseID)) \(setsAndReps($0))" }
    }
}
