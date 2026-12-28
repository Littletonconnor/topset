import Contracts
import Foundation
import Training

/// Bringing up a muscle in words, for the week's page, the program's row and the pages behind them.
public enum BringUpText {
    /// "Side delts" or "Chest and side delts".
    public static func names(_ muscles: [BlockChoices.Focus]) -> String {
        muscles.enumerated().map { $0.offset == 0 ? $0.element.name : $0.element.name.lowercased() }
            .formatted(.list(type: .and))
    }

    /// "Side delts come up", "Chest comes up".
    public static func title(_ muscles: [BlockChoices.Focus]) -> String {
        isPlural(muscles)
            ? String(localized: "\(names(muscles)) come up") : String(localized: "\(names(muscles)) comes up")
    }

    /// "Side delts, 6 weeks on", or "Side delts, week 2 of 6".
    public static func progress(_ run: BringUpRun, at date: Date = .now) -> String {
        run.isDone(at: date)
            ? over(run)
            : String(localized: "\(names(run.muscles)), week \(run.week(at: date)) of \(BringUp.weeks)")
    }

    /// "Side delts, 6 weeks on".
    static func over(_ run: BringUpRun) -> String {
        String(localized: "\(names(run.muscles)), \(BringUp.weeks) weeks on")
    }

    /// "6 sets a week now, 11 for the next 6 weeks."
    public static func sets(_ gain: BringUpTrade.Gain) -> String {
        String(
            localized:
                "\(HouseText.sets(gain.from)) sets a week now, \(HouseText.sets(gain.to)) for the next \(BringUp.weeks) weeks."
        )
    }

    /// Why the others don't lose size, and what it does to the clock.
    public static func holding(_ trade: BringUpTrade) -> String {
        let time =
            trade.minutes > steadyMinutes
            ? String(localized: "Workouts run up to \(trade.minutes) min longer.")
            : String(localized: "Workouts take about the same time.")
        guard !trade.holds.isEmpty else { return String(localized: "Every other muscle keeps its sets. \(time)") }
        return String(
            localized: "Muscle keeps its size on far fewer sets than it took to build. The rest stays as it is. \(time)"
        )
    }

    /// A few minutes either way is the same workout.
    static let steadyMinutes = 3

    /// Under a muscle's name on the program: "11 sets a week, trained first", or where to look once it is over.
    public static func detail(_ run: BringUpRun, at date: Date = .now) -> String {
        guard !run.isDone(at: date) else { return String(localized: "See what the extra sets did") }
        let sets = run.muscles.map { HouseText.sets($0.sets(in: run.after.days)) }.formatted(.list(type: .and))
        return String(localized: "\(sets) sets a week, trained first")
    }

    /// "Side delts keep 6 sets a week", what the muscle holds on once another comes up.
    public static func keeps(_ run: BringUpRun, in even: ProgramSpec) -> String {
        let sets = run.muscles.map { HouseText.sets($0.sets(in: even.days)) }.formatted(.list(type: .and))
        return isPlural(run.muscles)
            ? String(localized: "\(names(run.muscles)) keep \(sets) sets a week")
            : String(localized: "\(names(run.muscles)) keeps \(sets) sets a week")
    }

    /// How the other lifts did on fewer sets; nil with none to compare.
    public static func others(_ result: BringUpResult) -> String? {
        guard result.held + result.slipped.count > 0 else { return nil }
        switch result.slipped.count {
        case 0: return String(localized: "Every other lift held or went up.")
        case 1:
            return String(localized: "\(Catalog.name(result.slipped[0])) slipped a little. The rest held or went up.")
        default:
            return String(
                localized: "\(result.slipped.count) other lifts slipped a little, so their sets are due back.")
        }
    }

    /// "20 × 12 → 25 × 14".
    public static func change(_ lift: BringUpResult.Lift) -> String {
        "\(CoachText.set(lift.start)) → \(CoachText.set(lift.now))"
    }

    /// For a muscle with no room for more: what to do instead.
    public static func full(_ muscles: [BlockChoices.Focus]) -> String {
        muscles.count == 1
            ? String(localized: "\(names(muscles)) can’t use more sets. Add weight or reps there instead.")
            : String(localized: "Pick one of them: together they’d take more sets than you can recover from.")
    }

    private static func isPlural(_ muscles: [BlockChoices.Focus]) -> Bool {
        muscles.count > 1 || muscles.contains { $0.name.hasSuffix("s") }
    }
}
