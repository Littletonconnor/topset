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
        // Up to a whole pound or kilogram, so "0 lb to go" never shows.
        let unit = WeightUnit.current
        let left = max(1, unit.fromPounds(next.atLb - e1rmLb).rounded(.up))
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
    static func example(_ lift: LiftStanding) -> [(label: String, value: String)]? {
        guard case .level(let reading, let set, _) = lift.reading, let level = lift.level else { return nil }
        // Everyone under Novice's bar is a Beginner, so theirs has a top and no bottom.
        let range =
            level == 0
            ? lift.bars[1].weight.map { String(localized: "under \($0)") }
            : lift.bars[level].weight.map { String(localized: "from \($0)") }
        return [
            (
                String(localized: "Best set"),
                WorkSet(loadLb: set.loadLb, reps: set.reps, rpe: set.rpe).display
            ),
            (String(localized: "Est. max"), loadLabel(set.e1rmLb, whole: true)),
            (levelName(reading.level), range ?? ""),
        ]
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
