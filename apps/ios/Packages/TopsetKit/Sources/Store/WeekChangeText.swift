import Contracts
import Foundation
import Training

/// A week's question in words: its card on the week's page, its line on Today and what a yes did.
public enum WeekChangeText {
    /// A card's words: what it is about, the change it makes and its two answers.
    public struct Card: Hashable, Sendable {
        public var title: String
        public var detail: String
        /// The lift that pictures the change, or the symbol in its place.
        public var lift: String?
        public var symbol: String
        public var change: String
        public var changeDetail: String
        public var yes: String
        /// Not now, or the page with the proof behind it; nil when there is only one answer.
        public var other: String?

        public init(
            title: String, detail: String, lift: String?, symbol: String = "arrow.down.right", change: String,
            changeDetail: String, yes: String, other: String?
        ) {
            self.title = title
            self.detail = detail
            self.lift = lift
            self.symbol = symbol
            self.change = change
            self.changeDetail = changeDetail
            self.yes = yes
            self.other = other
        }
    }

    public static func card(_ change: WeekChange) -> Card {
        switch change {
        case .maxes(let steps): maxes(steps)
        case .lighter(let offer): lighter(offer)
        case .evenSets(let end): evenSets(end)
        case .ownSets(let find): ownSets(find)
        case .weight(let ask): weight(ask)
        }
    }

    /// Under "How week 3 went" on Today: "Next week could go lighter".
    public static func today(_ change: WeekChange) -> String {
        guard case .lighter(let offer) = change else { return card(change).title }
        guard offer.week != nil else { return String(localized: "A lighter week would help") }
        return offer.isUnderWay
            ? String(localized: "This week could go lighter") : String(localized: "Next week could go lighter")
    }

    /// What a yes did: "Next week runs lighter".
    static func done(_ change: WeekChange) -> String {
        switch change {
        case .maxes: return String(localized: "Your new maxes are in")
        case .lighter(let offer):
            guard offer.week != nil else { return String(localized: "Go lighter in your next workouts") }
            return offer.isUnderWay
                ? String(localized: "This week runs lighter") : String(localized: "Next week runs lighter")
        case .evenSets: return String(localized: "Every muscle has its sets back")
        case .ownSets(let find): return changed(find.group, to: Double(find.best.sets))
        case .weight: return String(localized: "Your weight goal is set")
        }
    }

    private static func maxes(_ steps: MaxSteps) -> Card {
        let down = steps.lifts.count { $0.step.to < $0.step.from }
        let isUp = steps.lifts.contains { $0.step.to > $0.step.from }
        return Card(
            title: MaxText.title(steps), detail: earned(steps), lift: steps.lead?.id,
            change: isUp
                ? MaxText.detail(steps)
                : down == 1 ? String(localized: "1 lift comes down") : String(localized: "\(down) lifts come down"),
            changeDetail: steps.weeks == 1
                ? String(localized: "For the next week") : String(localized: "For the next \(steps.weeks) weeks"),
            yes: String(localized: "Use these"),
            other: steps.lifts.count > 1
                ? String(localized: "See all \(steps.lifts.count)") : String(localized: "See why"))
    }

    /// "You did 265 × 5 and only needed 3 reps".
    private static func earned(_ steps: MaxSteps) -> String {
        guard let step = steps.lead?.step else { return "" }
        if step.to < step.from { return String(localized: "You came up short twice in a row") }
        guard let past = step.pastPlan else { return String(localized: "You got every rep the program asked for") }
        return past.planned == 1
            ? String(localized: "You did \(loadText(past.loadLb)) × \(past.reps) and only needed 1 rep")
            : String(localized: "You did \(loadText(past.loadLb)) × \(past.reps) and only needed \(past.planned) reps")
    }

    private static func lighter(_ offer: EarlyDeload) -> Card {
        let names = offer.names.formatted(.list(type: .and))
        let title =
            offer.week == nil
            ? String(localized: "Take a lighter week")
            : offer.isUnderWay
                ? String(localized: "Take this week lighter") : String(localized: "Take next week lighter")
        let stop =
            EffortScale.current == .rpe
            ? String(localized: "Up to 3 fewer sets a lift, stop at RPE 6")
            : String(localized: "Up to 3 fewer sets a lift, 4 or more reps left")
        return Card(
            title: title, detail: String(localized: "\(names) are stuck"), lift: offer.exerciseIDs.first,
            change: offer.lighter ?? String(localized: "Lighter weights"),
            // The program holds the effort back itself.
            changeDetail: offer.week == nil ? stop : String(localized: "Up to 3 fewer sets a lift"),
            yes: offer.week == nil ? String(localized: "Got it") : String(localized: "Make it lighter"),
            other: offer.week == nil ? nil : String(localized: "Not now"))
    }

    private static func evenSets(_ end: BringUpEnd) -> Card {
        Card(
            title: BringUpText.over(end.run),
            detail: end.lift.map { "\(Catalog.name($0.exerciseID)) \(BringUpText.change($0))" }
                ?? String(localized: "The extra sets are done"),
            lift: end.lift?.exerciseID ?? end.run.muscles.first?.liftID,
            change: String(localized: "Every muscle gets its sets back"),
            changeDetail: BringUpText.keeps(end.run, in: end.even), yes: String(localized: "Even sets again"),
            other: String(localized: "See choices"))
    }

    /// "Chest: 12 sets a week from next week".
    public static func changed(_ group: MuscleGroup, to sets: Double) -> String {
        String(localized: "\(PlanReview.name(group)): \(HouseText.sets(sets)) sets a week from next week")
    }

    private static func ownSets(_ find: OwnSetsFind) -> Card {
        let fewer = Int((find.planned - Double(find.best.sets)).rounded())
        let change =
            switch fewer {
            case 1: String(localized: "1 fewer set a week")
            case -1: String(localized: "1 more set a week")
            case ..<0: String(localized: "\(-fewer) more sets a week")
            default: String(localized: "\(fewer) fewer sets a week")
            }
        let time =
            abs(find.minutes) < OwnSetsText.sameMinutes
            ? String(localized: "Your workouts take about the same time")
            : find.minutes > 0
                ? String(localized: "Saves you about \(OwnSetsText.minutes(find))")
                : String(localized: "Adds about \(OwnSetsText.minutes(find))")
        return Card(
            title: OwnSetsText.title(find), detail: OwnSetsText.detail(find), lift: find.own.exerciseID,
            change: change, changeDetail: time, yes: OwnSetsText.button(find), other: String(localized: "See why"))
    }

    private static func weight(_ ask: WeightAsk) -> Card {
        let words: (title: String, detail: String) =
            switch ask {
            case .offer:
                (
                    String(localized: "What should your weight do?"),
                    String(localized: "You’ve weighed in a few times lately")
                )
            case .done(let read): WeightGoalText.done(read)
            }
        return Card(
            title: words.title, detail: words.detail, lift: nil, symbol: "scalemass",
            change: String(localized: "Gain, hold or lose"),
            changeDetail: String(localized: "At a good pace for lifting"), yes: String(localized: "Pick one"),
            other: String(localized: "Not now"))
    }
}
