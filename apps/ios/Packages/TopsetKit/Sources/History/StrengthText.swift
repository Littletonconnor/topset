import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// Every line a lift's level and its rack write, apart from the views so each wording is tested.
enum StrengthText {
    /// The words in the sky: one thing large, one line under it.
    struct Header: Equatable {
        let title: String
        let detail: String?
    }

    /// "Intermediate".
    nonisolated static func levelName(_ level: LiftLevel.Level) -> String { level.rawValue.capitalized }

    /// "14 lb" for a gain in 12 weeks, or "Stronger" from a friend whose weights are yet to show. Nil under half a
    /// percent, so a flat or falling lift shows only its level.
    static func gain(_ percent: Double?, lb: Double?) -> String? {
        guard let percent, percent >= 0.5 else { return nil }
        return gainInWeight(percent, lb: lb) ?? String(localized: "Stronger")
    }

    /// The same, nil without a weight to show.
    static func gainInWeight(_ percent: Double?, lb: Double?) -> String? {
        guard let percent, percent >= 0.5, let lb, loadText(lb, whole: true) != "0" else { return nil }
        return loadLabel(lb, whole: true)
    }

    /// "14 lb stronger in 12 weeks".
    static func spokenGain(_ row: StrengthRowRecord) -> String {
        gainInWeight(row.gainPct, lb: row.gainLb).map { String(localized: "\($0) stronger in 12 weeks") }
            ?? String(localized: "Stronger in 12 weeks")
    }

    /// The level on a lift's page, or what gives one, where a tap leads to the rest.
    static func row(_ lift: LiftStanding, now: Date = .now) -> String {
        lift.reading == .details ? String(localized: "Add your details") : header(lift, now: now).title
    }

    static func header(_ lift: LiftStanding, now: Date = .now) -> Header {
        switch lift.reading {
        case .level(let reading, let set, let from): level(reading, e1rmLb: set.e1rmLb, from: from)
        case .details:
            Header(
                title: String(localized: "Find your level"),
                detail: String(localized: "It depends on your sex, body weight and age."))
        case .rate(let set):
            Header(title: String(localized: "One tap to go"), detail: ask(set, now: now))
        case .hardSet:
            Header(title: String(localized: "One set to go"), detail: String(localized: "\(counts())."))
        case .gains: gains(lift.own)
        }
    }

    private static func level(_ reading: LiftLevel.Reading, e1rmLb: Double, from: LiftLevel.Level?) -> Header {
        let name = levelName(reading.level)
        if let from {
            return Header(
                title: name, detail: String(localized: "Up from \(levelName(from)) today"))
        }
        guard let next = reading.next else {
            return Header(title: name, detail: String(localized: "The top bar is yours"))
        }
        // Between the two numbers on the page, so the sum is right; "0 lb to go" never shows.
        let unit = WeightUnit.current
        let start = unit.fromPounds(StrengthBars.startLb(next.atLb))
        let left = max(1, start.rounded() - unit.fromPounds(e1rmLb).rounded())
        let load = loadLabel(unit.toPounds(left), unit: unit, whole: true)
        return Header(
            title: name, detail: String(localized: "\(load) to \(levelName(next.level))"))
    }

    private static func gains(_ own: OwnStrength.Lift?) -> Header {
        if let gain = gainInWeight(own?.gain, lb: own?.gainLb) {
            return Header(title: String(localized: "\(gain) stronger"), detail: String(localized: "In 12 weeks"))
        }
        if let max = own?.bestE1RMLb {
            return Header(title: loadLabel(max, whole: true), detail: String(localized: "Est. max"))
        }
        if let best = own?.best {
            return Header(title: best.display, detail: String(localized: "Best set"))
        }
        return Header(
            title: String(localized: "Give it a go"), detail: String(localized: "Your first set starts your numbers."))
    }

    /// "How hard was today’s set?", "How hard was Tuesday’s set?".
    static func ask(_ set: OwnStrength.Unrated, now: Date = .now, calendar: Calendar = .current) -> String {
        guard set.localDate != LocalDate.string(for: now, calendar: calendar),
            let date = LocalDate.date(from: set.localDate, calendar: calendar)
        else { return String(localized: "How hard was today’s set?") }
        return String(localized: "How hard was \(date.formatted(.dateTime.weekday(.wide)))’s set?")
    }

    /// The sets that earn a level: "10 reps or fewer, at RPE 8 or more".
    static func counts(_ effort: EffortScale = .current) -> String {
        let reps = LiftStrength.levelMaxReps
        return effort == .rpe
            ? String(localized: "\(reps) reps or fewer, at RPE \(decimalText(LiftStrength.levelMinRPE)) or more")
            : String(
                localized:
                    "\(reps) reps or fewer, with \(decimalText(RPE.repsInReserve(LiftStrength.levelMinRPE))) or fewer left"
            )
    }

    /// The lifter's own best set worked through to its level, step by step.
    static func example(_ lift: LiftStanding) -> [Step]? {
        guard case .level(let reading, let set, _) = lift.reading else { return nil }
        return [
            Step(
                label: String(localized: "Best set"),
                value: WorkSet(loadLb: set.loadLb, reps: set.reps, rpe: set.rpe).display),
            Step(
                label: String(localized: "Est. max"), detail: String(localized: "The most you could lift once"),
                value: loadLabel(set.e1rmLb, whole: true)),
            Step(label: levelName(reading.level), value: range(lift) ?? ""),
        ]
    }

    struct Step: Equatable {
        let label: String
        var detail: String?
        let value: String
    }

    /// The est. maxes a level holds: "222 to 283 lb", "under 166 lb", "from 353 lb".
    private static func range(_ lift: LiftStanding) -> String? {
        guard let level = lift.level, lift.lines.indices.contains(level) else { return nil }
        let unit = WeightUnit.current
        guard level > 0, level + 1 < lift.lines.count else { return lift.bars[level].weight }
        let start = StrengthBars.startLb(lift.lines[level])
        let end = StrengthBars.startLb(lift.lines[level + 1]) - unit.toPounds(1)
        return String(localized: "\(loadText(start, whole: true)) to \(loadLabel(end, whole: true))")
    }

    /// "260 lb is Intermediate": why the level is theirs, in one line.
    static func verdict(_ lift: LiftStanding) -> String? {
        guard case .level(let reading, let set, _) = lift.reading else { return nil }
        return String(localized: "\(loadLabel(set.e1rmLb, whole: true)) is \(levelName(reading.level))")
    }

    /// Which sets earn a level, and why a higher est. max elsewhere didn't.
    static func whatCounts(_ lift: LiftStanding) -> String {
        let rule = String(localized: "\(counts()), in the last 6 months.")
        guard case .level(_, let set, _) = lift.reading, let best = lift.own?.bestE1RMLb,
            best > set.e1rmLb, loadText(best, whole: true) != loadText(set.e1rmLb, whole: true)
        else { return rule }
        let other = String(
            localized: "Your \(loadLabel(best, whole: true)) est. max came from a set that doesn’t count here.")
        return "\(rule) \(other)"
    }

    /// What reaches the next level, with a set like the lifter's best that would do it.
    static func movingUp(_ lift: LiftStanding) -> String {
        let moves = String(localized: "The weights move with your body weight.")
        guard case .level(let reading, let set, _) = lift.reading, let next = reading.next else { return moves }
        let goal = StrengthBars.startLb(next.atLb)
        let reach = String(
            localized: "\(levelName(next.level)) starts at an est. max of \(loadLabel(goal, whole: true)).")
        guard let better = set.reaching(goal, lift: lift.id) else { return "\(reach) \(moves)" }
        return String(localized: "\(reach) \(better.display) gets you there. \(moves)")
    }

    /// "Male, 180 lb, 31": what a level is compared with.
    static func details(_ details: LifterDetails) -> String {
        [
            details.sex.map { $0.prefix(1).uppercased() + $0.dropFirst() },
            details.bodyweightLb.map { loadLabel($0, whole: true) }, details.age.map { "\($0)" },
        ]
        .compactMap { $0 }.joined(separator: ", ")
    }
}

extension LiftStrength.LevelSet {
    /// The lightest set of the same reps and effort a gym can load whose est. max reaches a goal.
    fileprivate func reaching(_ goalLb: Double, lift: String) -> WorkSet? {
        guard let type = Catalog.exercise(lift)?.loadingType else { return nil }
        let rir = RPE.repsInReserve(rpe)
        var load = Loads.snap(goalLb * loadLb / e1rmLb, loadingType: type, mode: .down)
        // An est. max is rounded, so the first guess can be a plate short.
        for _ in 0..<4 {
            if E1RM.epley(loadLb: load, reps: reps, rir: rir) >= goalLb {
                return WorkSet(loadLb: load, reps: reps, rpe: rpe)
            }
            guard let next = Loads.next(after: load, step: 0.1, loadingType: type) else { return nil }
            load = next
        }
        return nil
    }
}
