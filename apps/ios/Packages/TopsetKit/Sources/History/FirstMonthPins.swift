import DesignSystem
import Foundation
import Store
import Training

/// A lifter's first month as loading pins: the lift that went up most on day 1 beside now, what it gained in gold, or a
/// plate for each workout, week by week, when nothing went up yet.
enum FirstMonthPins {
    /// A pin's most plates.
    private static let most = 10.0
    /// What one plate can stand for, so the count stays easy to read.
    private static let steps: [Double] = [1, 2.5, 5, 10, 20, 25, 50, 100, 200]

    static func pins(_ month: FirstMonth, today: String) -> [PlatePins.Pin] {
        guard let lift = month.best else { return weeks(month.weeks) }
        let counts = plates(value(lift.from, of: lift), value(lift.now, of: lift))
        let days = (FirstMonthText.start(lift, in: month), FirstMonthText.end(month, today: today))
        let figures = (FirstMonthText.figure(lift.from, of: lift), FirstMonthText.figure(lift.now, of: lift))
        return [
            .init(
                id: "then", label: days.0, detail: figures.0, done: counts.then, spoken: "\(days.0), \(figures.0)"),
            .init(
                id: "now", label: days.1, detail: figures.1, done: counts.now, best: counts.now - counts.then,
                spoken: "\(days.1), \(figures.1)"),
        ]
    }

    private static func weeks(_ weeks: [Int]) -> [PlatePins.Pin] {
        weeks.enumerated().map { index, done in
            let name = String(localized: "Week \(index + 1)")
            let said = done == 1 ? String(localized: "1 workout") : String(localized: "\(done) workouts")
            // More weeks than four have no room for the word.
            return .init(
                id: "\(index)", label: weeks.count > 5 ? "\(index + 1)" : name, done: done, spoken: "\(name), \(said)")
        }
    }

    /// The plates on each pin, in step with the two figures. A gain too small for a plate of its own still gets one.
    static func plates(_ then: Double, _ now: Double) -> (then: Int, now: Int) {
        let top = max(then, now)
        let step = steps.first { top / $0 <= most } ?? top / most
        var counts = [then, now].map { max(1, Int(($0 / step).rounded())) }
        if then != now, counts[0] == counts[1] { counts[now > then ? 1 : 0] += 1 }
        return (counts[0], counts[1])
    }

    /// The weight in the lifter's unit, or the reps of a lift that went up in reps.
    private static func value(_ mark: FirstMonth.Mark, of lift: FirstMonth.Lift) -> Double {
        if case .weight = lift.change { return WeightUnit.current.fromPounds(mark.loadLb) }
        return Double(mark.reps)
    }
}
