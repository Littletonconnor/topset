import Foundation
import Training

/// The round number an estimated 1RM is climbing toward. Barbell lifts count
/// in 45 lb plates a side (135, 225, 315, 405…); every other lift in steps of
/// 25 lb, or 10 lb under 50.
struct Milestone: Hashable, Sendable {
    let loadLb: Double
    /// "Three plates", or nil when the milestone isn't a plate count.
    let name: String?

    /// The first milestone above `lb`.
    static func next(above lb: Double, loading: LoadingType) -> Milestone {
        milestone(after: lb, loading: loading, above: true)
    }

    /// The highest milestone at or below `lb`, the start of the progress bar.
    static func last(atOrBelow lb: Double, loading: LoadingType) -> Milestone {
        milestone(after: lb, loading: loading, above: false)
    }

    private static func milestone(after lb: Double, loading: LoadingType, above: Bool) -> Milestone {
        if loading == .barbell {
            // Under the empty bar there is nothing to count from yet.
            if !above && lb < 45 { return Milestone(loadLb: 0, name: nil) }
            let plates = above ? Int(((lb - 45) / 90).rounded(.down)) + 1 : max(0, Int(((lb - 45) / 90).rounded(.down)))
            return Milestone(loadLb: 45 + Double(plates) * 90, name: plateName(plates))
        }
        let step: Double = lb < 50 ? 10 : 25
        let base = (lb / step).rounded(.down) * step
        return Milestone(loadLb: above ? base + step : base, name: nil)
    }

    private static func plateName(_ plates: Int) -> String? {
        switch plates {
        case 0: "The bar"
        case 1: "One plate"
        case 2: "Two plates"
        case 3: "Three plates"
        case 4: "Four plates"
        case 5: "Five plates"
        case 6: "Six plates"
        default: nil
        }
    }

    /// "Three plates, 315" or "Next: 100 lb".
    var title: String {
        name.map { "\($0), \(poundsText(loadLb))" } ?? "\(poundsText(loadLb)) lb"
    }
}
