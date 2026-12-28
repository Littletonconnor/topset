import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// What the card says, and what wears the ring, worked out from the practice.
extension GuideModel {
    /// The card for this moment.
    var card: Practice.Card {
        let isLast = page == pages.last
        return Practice.Card(
            step: Self.step(page, in: pages), done: pages.map { tried.contains($0) || ($0 == page && isTried) },
            page: pages.firstIndex(of: page) ?? 0, words: words, isTried: isTried, hasBack: page != pages.first,
            buttons: Practice.Card.Buttons(
                next: isLast ? String(localized: "Done") : String(localized: "Next"),
                leave: String(localized: "Close")))
    }

    /// "2 of 6".
    static func step(_ page: GuidePage, in pages: [GuidePage]) -> String {
        String(localized: "\((pages.firstIndex(of: page) ?? 0) + 1) of \(pages.count)")
    }

    private var words: GuideScript.Words {
        switch page {
        case .form: script.form(isOpen: practice.isOpen(.howToSheet), wasRead: isTried)
        case .log: script.log(isLogged: isTried)
        case .rate: script.rate(rating)
        case .weight: script.weight(change: stage.nextTime?.change, sawReason: isTried)
        case .swap: script.swap(swap)
        case .race: script.race(race)
        case .draft: script.draft(draft, author: lifter.ai ?? "")
        }
    }

    /// The page's own thing was done.
    private var isTried: Bool {
        guard isReady else { return false }
        return switch page {
        case .form: practice.visited.contains(.howToSheet)
        case .log: firstSet?.isLogged ?? false
        case .rate: firstSet?.rpe != nil
        case .weight: practice.visited.contains(.resultSheet)
        case .swap: stage.swappedLift != nil
        case .race: race == .done
        case .draft: draft != .open
        }
    }

    /// The control that wears the ring; nil once there is nothing left to try.
    var target: Practice.Target? {
        guard isReady else { return nil }
        return switch page {
        case .form: isTried ? nil : .liftMenu
        case .log: isTried ? nil : .logSet
        case .rate: rating == .waiting ? .rateSet : nil
        case .weight: isTried ? nil : .nextTime
        case .swap: swap == .waiting ? .liftMenu : nil
        case .race:
            switch race {
            case .choose: .race
            case .send: .sendRace
            case .done: nil
            }
        case .draft: draft == .open ? .accept : nil
        }
    }

    private var script: GuideScript { GuideScript(countsRepsLeft: lifter.athlete.experience == .new) }

    private var firstSet: WorkoutSet? { stage.mainLift?.orderedSets.first }

    private var rating: GuideScript.Rating {
        guard isReady else { return .waiting }
        if practice.isOpen(.keypad) { return .keypad }
        guard let sets = stage.mainLift?.orderedSets, let first = sets.first, let rpe = first.rpe,
            let from = first.loadLb
        else { return .waiting }
        return .rated(rpe: rpe, fromLb: from, toLb: sets.first { !$0.isLogged }?.loadLb ?? from)
    }

    private var swap: GuideScript.Swap {
        guard isReady else { return .waiting }
        if let lift = stage.swappedLift { return .swapped(Self.start(of: lift), fromNowOn: stage.programChanged) }
        return practice.isOpen(.swapSheet) ? .choosing : .waiting
    }

    static func start(of lift: WorkoutExercise) -> GuideScript.Start {
        guard lift.loadMode == .weight else { return .repsOnly }
        guard let load = lift.targetLoadLb else { return .unknown }
        let isPair = Catalog.exercise(lift.exerciseID)?.loadingType == .dumbbell && !lift.exerciseID.contains("single")
        return isPair ? .eachHand(load) : .weight
    }

    private var race: GuideScript.Race {
        // Before the sheet is up the page says what it will; once sent or closed, what comes next.
        guard isReady, showsSheet || !sheetWasShown else { return isReady ? .done : .choose }
        return practice.isOpen(.racePicked) ? .send : .choose
    }

    private var draft: GuideScript.Draft {
        guard isReady else { return .open }
        if showsSheet || !sheetWasShown { return .open }
        return stage.isDraftOpen ? .putAway : .accepted
    }
}
