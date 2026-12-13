import Foundation
import Training

/// The round number an estimated 1RM is climbing toward. Barbell lifts climb
/// the loads lifters name by their plates: in pounds the bar, a 10 a side
/// (65), a 25 a side (95), then 45s (135, 225, 315, 405…); in kilograms the
/// bar, 10s (40), 15s (50), then 20s (60, 100, 140…). Every other lift
/// climbs in round steps of its unit.
struct Milestone: Hashable, Sendable {
    let loadLb: Double
    /// "a 25 a side", "two 45s a side", or nil when the milestone isn't a plate load.
    let plates: String?

    /// The first milestone above `lb`.
    static func next(above lb: Double, loading: LoadingType, unit: WeightUnit = .current) -> Milestone {
        let ladder = Ladder(unit)
        if loading == .barbell {
            return barbell(upTo: lb, ladder).first { $0.loadLb > lb } ?? Milestone(loadLb: ladder.bar, plates: nil)
        }
        let step = ladder.step(below: lb)
        return Milestone(loadLb: (lb / step).rounded(.down) * step + step, plates: nil)
    }

    /// The highest milestone at or below `lb`, the start of the progress bar.
    /// Under the empty bar there is nothing to count from yet, so 0.
    static func last(atOrBelow lb: Double, loading: LoadingType, unit: WeightUnit = .current) -> Milestone {
        let ladder = Ladder(unit)
        if loading == .barbell {
            return barbell(upTo: lb, ladder).last { $0.loadLb <= lb } ?? Milestone(loadLb: 0, plates: nil)
        }
        let step = ladder.step(below: lb)
        return Milestone(loadLb: (lb / step).rounded(.down) * step, plates: nil)
    }

    /// The round numbers in one unit, in pounds. Pounds: a 45 lb bar, 10s and
    /// 25s, then pairs of 45s; 10 lb steps under 50, else 25. Kilograms: a
    /// 20 kg bar, 10s, 15s, then 20s; 5 kg steps under 25, else 10.
    private struct Ladder {
        let unit: WeightUnit
        let bar: Double
        let small: (plate: Double, total: Double)
        let medium: (plate: Double, total: Double)
        let big: Double
        let bigText: String

        init(_ unit: WeightUnit) {
            self.unit = unit
            let values = unit == .pounds ? (45.0, 10.0, 25.0, 45.0) : (20.0, 10.0, 15.0, 20.0)
            bar = unit.toPounds(values.0)
            small = (values.1, unit.toPounds(values.0 + 2 * values.1))
            medium = (values.2, unit.toPounds(values.0 + 2 * values.2))
            big = unit.toPounds(2 * values.3)
            bigText = decimalText(values.3)
        }

        func step(below lb: Double) -> Double {
            let shown = unit.fromPounds(lb)
            return unit == .pounds ? (shown < 50 ? 10 : 25) : unit.toPounds(shown < 25 ? 5 : 10)
        }
    }

    /// The barbell ladder up to one rung past `lb`.
    private static func barbell(upTo lb: Double, _ ladder: Ladder) -> [Milestone] {
        var rungs = [
            Milestone(loadLb: ladder.bar, plates: "just the bar"),
            Milestone(loadLb: ladder.small.total, plates: "a \(decimalText(ladder.small.plate)) a side"),
            Milestone(loadLb: ladder.medium.total, plates: "a \(decimalText(ladder.medium.plate)) a side"),
        ]
        var count = 1
        while rungs.last.map({ $0.loadLb <= lb }) ?? true {
            rungs.append(
                Milestone(loadLb: ladder.bar + Double(count) * ladder.big, plates: platesText(count, ladder.bigText)))
            count += 1
        }
        return rungs
    }

    private static func platesText(_ count: Int, _ plate: String) -> String {
        let words = ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
        let number = count < words.count ? words[count] : String(count)
        return "\(number) \(plate)\(count == 1 ? "" : "s") a side"
    }

    /// The chart's dashed line: "315 lb".
    var title: String { loadLabel(loadLb) }
}
