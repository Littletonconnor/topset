import Foundation
import Training

/// The round number an estimated 1RM is climbing toward. Barbell lifts climb
/// the loads lifters name by their plates: the bar, a 10 a side (65), a 25 a
/// side (95), then 45s (135, 225, 315, 405…). Every other lift climbs in
/// steps of 25 lb, or 10 lb under 50.
struct Milestone: Hashable, Sendable {
    let loadLb: Double
    /// "a 25 a side", "two 45s a side", or nil when the milestone isn't a plate load.
    let plates: String?

    /// The first milestone above `lb`.
    static func next(above lb: Double, loading: LoadingType) -> Milestone {
        if loading == .barbell {
            return barbell(upTo: lb).first { $0.loadLb > lb } ?? Milestone(loadLb: 45, plates: nil)
        }
        let step: Double = lb < 50 ? 10 : 25
        return Milestone(loadLb: (lb / step).rounded(.down) * step + step, plates: nil)
    }

    /// The highest milestone at or below `lb`, the start of the progress bar.
    /// Under the empty bar there is nothing to count from yet, so 0.
    static func last(atOrBelow lb: Double, loading: LoadingType) -> Milestone {
        if loading == .barbell {
            return barbell(upTo: lb).last { $0.loadLb <= lb } ?? Milestone(loadLb: 0, plates: nil)
        }
        let step: Double = lb < 50 ? 10 : 25
        return Milestone(loadLb: (lb / step).rounded(.down) * step, plates: nil)
    }

    /// The barbell ladder up to one rung past `lb`.
    private static func barbell(upTo lb: Double) -> [Milestone] {
        var ladder = [
            Milestone(loadLb: 45, plates: "just the bar"),
            Milestone(loadLb: 65, plates: "a 10 a side"),
            Milestone(loadLb: 95, plates: "a 25 a side"),
        ]
        var count = 1
        while ladder.last.map({ $0.loadLb <= lb }) ?? true {
            ladder.append(Milestone(loadLb: 45 + Double(count) * 90, plates: platesText(count)))
            count += 1
        }
        return ladder
    }

    private static func platesText(_ count: Int) -> String {
        let words = ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
        let number = count < words.count ? words[count] : String(count)
        return "\(number) 45\(count == 1 ? "" : "s") a side"
    }

    /// The chart's dashed line: "315 lb".
    var title: String { "\(poundsText(loadLb)) lb" }
}
