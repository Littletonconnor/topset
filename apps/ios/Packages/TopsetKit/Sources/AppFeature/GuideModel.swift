import Contracts
import DesignSystem
import Foundation
import Logging
import Observation
import Store
import SwiftData
import Training

/// Runs the practice pages of the guide: which page is up, the practice
/// database under it, and what the card says as the lifter taps. The card is
/// worked out from the practice itself, never from what a tap was meant to do.
@Observable
final class GuideModel {
    /// Who is going through the guide, and from where.
    struct Lifter {
        let athlete: Athlete
        /// The AI connected in setup, as cards name it; nil without one.
        let ai: String?
        /// Opened again from You: Close in place of Skip, and no Today page.
        let isReplaying: Bool
    }

    let pages: [GuidePage]
    private(set) var page: GuidePage
    private(set) var stage: PracticeStage
    let practice = Practice()
    /// The start-a-challenge or review sheet over the practice Today.
    var showsSheet = false
    /// That sheet came up since the page turned, so its absence means it was closed.
    private var sheetWasShown = false

    @ObservationIgnored private let lifter: Lifter
    @ObservationIgnored private var stages: [PracticeStage.Scene: PracticeStage] = [:]
    @ObservationIgnored private let onTurn: (GuidePage) -> Void
    @ObservationIgnored private let onLeave: () -> Void

    private var script: GuideScript { GuideScript(countsRepsLeft: lifter.athlete.experience == .new) }

    /// Nil when the practice can't be built; the guide then steps aside.
    /// - Parameters:
    ///   - start: the page to open on, for a guide closed halfway.
    ///   - onTurn: a page came up, Today included, which the caller shows.
    ///   - onLeave: Skip, Close or Done.
    init?(
        _ lifter: Lifter, startingOn start: GuidePage, onTurn: @escaping (GuidePage) -> Void,
        onLeave: @escaping () -> Void
    ) {
        pages = GuidePage.pages(
            fixedWeights: lifter.athlete.preferences?.progression == .fixed, hasAI: lifter.ai != nil,
            replaying: lifter.isReplaying)
        let first = pages.contains(start) ? start : .log
        guard let scene = first.scene(author: lifter.ai ?? ""), let stage = PracticeStage(scene, like: lifter.athlete)
        else { return nil }
        self.lifter = lifter
        self.onTurn = onTurn
        self.onLeave = onLeave
        self.stage = stage
        page = first
        stages[scene] = stage
        practice.onBack = { [weak self] in self?.turn(by: -1) }
        practice.onNext = { [weak self] in self?.turn(by: 1) }
        practice.onLeave = { [weak self] in self?.leave() }
        arrive()
    }

    // MARK: Turning pages

    private func turn(by step: Int) {
        guard let index = pages.firstIndex(of: page) else { return }
        guard pages.indices.contains(index + step) else {
            if step > 0 { leave() }
            return
        }
        let next = pages[index + step]
        practice.withoutSheet { [weak self] in self?.open(next) }
    }

    private func open(_ next: GuidePage) {
        guard next != .today else { return onTurn(next) }
        guard let scene = next.scene(author: lifter.ai ?? ""), let stage = stage(for: scene) else { return onLeave() }
        Motion.animate(.enter) {
            self.stage = stage
            page = next
        }
        arrive()
        onTurn(next)
    }

    private func leave() {
        Diagnostics.note("guide left", area: "guide", ["page": .name(page.rawValue)])
        practice.withoutSheet(onLeave)
    }

    /// Sets the page up: its sheet is out of the way and nothing is tried yet.
    private func arrive() {
        showsSheet = false
        sheetWasShown = false
        practice.forgetVisits()
        // Rate a set needs one: a lifter who went past page 1 gets it logged for them.
        guard page == .rate, let set = stage.mainLift?.orderedSets.first, !set.isLogged else { return }
        WorkoutLog(context: stage.container.mainContext).log(set, via: .row, restSeconds: 180)
    }

    /// Today is on screen: its sheet comes up, as a tap would have opened it.
    func openSheet() {
        guard page == .challenge || page == .draft else { return }
        sheetWasShown = true
        showsSheet = true
    }

    /// Makes the page after this one while the lifter reads, so Next is instant.
    func prepareNext() {
        guard let index = pages.firstIndex(of: page), pages.indices.contains(index + 1),
            let scene = pages[index + 1].scene(author: lifter.ai ?? "")
        else { return }
        _ = stage(for: scene)
    }

    private func stage(for scene: PracticeStage.Scene) -> PracticeStage? {
        if let made = stages[scene] { return made }
        let made = PracticeStage(scene, like: lifter.athlete)
        stages[scene] = made
        return made
    }
}

extension GuideModel {
    /// The first AI connected, by the name the lifter knows it by.
    static func connectedAI(in context: ModelContext) -> String? {
        Profile(context: context).connections().first.map { $0.client == .other ? $0.displayName : $0.client.name }
    }
}

// MARK: What the card says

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
        switch page {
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
        switch page {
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

    private var firstSet: WorkoutSet? { stage.mainLift?.orderedSets.first }

    private var rating: GuideScript.Rating {
        if practice.isOpen(.keypad) { return .keypad }
        guard let sets = stage.mainLift?.orderedSets, let first = sets.first, let rpe = first.rpe,
            let from = first.loadLb
        else { return .waiting }
        return .rated(rpe: rpe, fromLb: from, toLb: sets.first { !$0.isLogged }?.loadLb ?? from)
    }

    private var swap: GuideScript.Swap {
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
        if practice.isOpen(.race) { return practice.isOpen(.raceStepsClosed) ? .done : .race }
        if practice.isOpen(.groupSide) { return .group }
        // Before the sheet is up the page says what it will; once closed, how to start.
        return showsSheet || !sheetWasShown ? .friend : .done
    }

    private var draft: GuideScript.Draft {
        if showsSheet || !sheetWasShown { return .open }
        return stage.isDraftOpen ? .putAway : .accepted
    }
}
