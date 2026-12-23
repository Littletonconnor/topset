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
            step: Self.step(page, in: pages), words: words, isTried: isTried, hasBack: page != pages.first,
            buttons: Practice.Card.Buttons(
                next: isLast ? String(localized: "Done") : String(localized: "Next"),
                leave: lifter.isReplaying ? String(localized: "Close") : String(localized: "Skip")))
    }

    /// "Practice · 2 of 6".
    static func step(_ page: GuidePage, in pages: [GuidePage]) -> String {
        String(localized: "Practice · \((pages.firstIndex(of: page) ?? 0) + 1) of \(pages.count)")
    }

    private var words: GuideScript.Words {
        switch page {
        case .log: script.log(isLogged: isTried)
        case .rate: script.rate(rating)
        case .weight: script.weight(change: stage.nextTime?.change, sawReason: isTried)
        case .swap: script.swap(swap)
        case .challenge: script.challenge(challenge)
        case .draft: script.draft(draft, author: lifter.ai ?? "")
        case .today: script.today
        }
    }

    /// The page's own thing was done.
    private var isTried: Bool {
        guard isReady else { return false }
        return switch page {
        case .log: firstSet?.isLogged ?? false
        case .rate: firstSet?.rpe != nil
        case .weight: practice.visited.contains(.resultSheet)
        case .swap: stage.swappedLift != nil
        case .challenge: challenge == .done || practice.visited.contains(.raceStepsClosed)
        case .draft: draft != .open
        case .today: true
        }
    }

    /// The control that wears the ring; nil once there is nothing left to try.
    var target: Practice.Target? {
        guard isReady else { return nil }
        return switch page {
        case .log: isTried ? nil : .logSet
        case .rate: rating == .waiting ? .rateSet : nil
        case .weight: isTried ? nil : .nextTime
        case .swap: swap == .waiting ? .liftMenu : nil
        case .challenge:
            switch challenge {
            case .friend: .group
            case .group: .race
            case .race: .closeSteps
            case .done: nil
            }
        case .draft: draft == .open ? .accept : nil
        case .today: nil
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
        guard practice.isOpen(.swapSheet) else { return .waiting }
        return .choosing(fromNowOn: practice.isOpen(.swapFromNowOn))
    }

    static func start(of lift: WorkoutExercise) -> GuideScript.Start {
        guard lift.loadMode == .weight else { return .repsOnly }
        guard let load = lift.targetLoadLb else { return .unknown }
        let isPair = Catalog.exercise(lift.exerciseID)?.loadingType == .dumbbell && !lift.exerciseID.contains("single")
        return isPair ? .eachHand(load) : .weight
    }

    private var challenge: GuideScript.Challenge {
        guard isReady else { return .friend }
        if practice.isOpen(.race) { return practice.isOpen(.raceStepsClosed) ? .done : .race }
        if practice.isOpen(.groupSide) { return .group }
        // Before the sheet is up the page says what it will; once closed, how to start.
        return showsSheet || !sheetWasShown ? .friend : .done
    }

    private var draft: GuideScript.Draft {
        guard isReady else { return .open }
        if showsSheet || !sheetWasShown { return .open }
        return stage.isDraftOpen ? .putAway : .accepted
    }
}
