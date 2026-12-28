import Contracts
import Foundation
import Training

extension PlanText {
    /// "Builds week to week", "As written for each week" or "Same each week".
    public static func eachWeek(_ plan: ProgramSpec) -> String {
        guard !plan.ramp, plan.days.contains(where: { $0.prescriptions.contains { !$0.byWeek.isEmpty } }) else {
            return ramp(plan.ramp)
        }
        return String(localized: "As written for each week")
    }

    /// The weeks a program writes out for a lift, a line for each run of weeks at the same numbers:
    /// "Week 2: 5 × 3 · 80%", "Weeks 3–4: 4 × 8 @ 8". Empty when every week is the same.
    public static func weekLines(_ prescription: Prescription, effort: EffortScale = .current) -> [String] {
        var runs: [(first: Int, last: Int, text: String)] = []
        for week in prescription.byWeek.map(\.week).sorted() {
            let slot = prescription.inWeek(week)
            let percent = slot.isSetBySet ? nil : slot.target.percent.map { "\(decimalText($0.pct))%" }
            let text = [work(slot, effort: effort), percent].compactMap(\.self).joined(separator: " · ")
            if let run = runs.last, run.last == week - 1, run.text == text {
                runs[runs.count - 1].last = week
            } else {
                runs.append((week, week, text))
            }
        }
        return runs.map { "\(weeks(from: $0.first, to: $0.last)): \($0.text)" }
    }

    /// "Weeks 2–4 have their own numbers. A change here holds in every week.", or nil when every week is the same.
    public static func weeksNote(_ prescription: Prescription) -> String? {
        let weeks = prescription.byWeek.map(\.week)
        guard let first = weeks.min(), let last = weeks.max() else { return nil }
        let own =
            first == last
            ? String(localized: "Week \(first) has its own numbers.")
            : String(localized: "Weeks \(first)–\(last) have their own numbers.")
        return own + " " + String(localized: "A change here holds in every week.")
    }
}
