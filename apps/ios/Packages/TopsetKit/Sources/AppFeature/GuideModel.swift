import Contracts
import DesignSystem
import Foundation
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
    /// The practice on screen. For a moment after a fast Next it is still the
    /// last page's, while `isReady` is false.
    private(set) var stage: PracticeStage
    /// The practice under this page is the page's own.
    private(set) var isReady = true
    let practice = Practice()
    /// The start-a-challenge or review sheet over the practice Today.
    var showsSheet = false
    /// That sheet came up since the page turned, so its absence means it was closed.
    private(set) var sheetWasShown = false

    @ObservationIgnored let lifter: Lifter
    @ObservationIgnored private var stages: [PracticeStage.Scene: PracticeStage] = [:]
    /// The practices being made, so a page turned early waits for the one under way.
    @ObservationIgnored private var making: [PracticeStage.Scene: Task<PracticeStage?, Never>] = [:]
    /// Puts the page's practice up once it is made, after a Next that came first.
    @ObservationIgnored private(set) var opening: Task<Void, Never>?
    @ObservationIgnored private let onTurn: (GuidePage) -> Void
    @ObservationIgnored private let onLeave: () -> Void

    /// Makes the first page's practice, then the guide on it. Nil when it
    /// can't be made; the guide then steps aside.
    /// - Parameters:
    ///   - start: the page to open on, for a guide closed halfway.
    ///   - onTurn: a page came up, Today included, which the caller shows.
    ///   - onLeave: Skip, Close or Done.
    static func make(
        _ lifter: Lifter, startingOn start: GuidePage, onTurn: @escaping (GuidePage) -> Void,
        onLeave: @escaping () -> Void
    ) async -> GuideModel? {
        let pages = pages(for: lifter)
        let first = pages.contains(start) ? start : .log
        guard let scene = first.scene(author: lifter.ai ?? ""),
            let stage = await PracticeStage.make(scene, like: lifter.athlete)
        else { return nil }
        let model = GuideModel(lifter, on: first, stage: stage, onTurn: onTurn, onLeave: onLeave)
        model.stages[scene] = stage
        return model
    }

    private static func pages(for lifter: Lifter) -> [GuidePage] {
        GuidePage.pages(
            fixedWeights: lifter.athlete.preferences?.progression == .fixed, hasAI: lifter.ai != nil,
            replaying: lifter.isReplaying)
    }

    private init(
        _ lifter: Lifter, on first: GuidePage, stage: PracticeStage, onTurn: @escaping (GuidePage) -> Void,
        onLeave: @escaping () -> Void
    ) {
        pages = Self.pages(for: lifter)
        self.lifter = lifter
        self.onTurn = onTurn
        self.onLeave = onLeave
        self.stage = stage
        page = first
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

    /// The card turns with the tap. The screen under it does too, unless its
    /// practice is still being made.
    private func open(_ next: GuidePage) {
        opening?.cancel()
        opening = nil
        guard let scene = next.scene(author: lifter.ai ?? "") else { return onTurn(next) }
        showsSheet = false
        sheetWasShown = false
        if let stage = stages[scene] {
            Motion.animate(.enter) {
                page = next
                show(stage)
            }
        } else {
            isReady = false
            Motion.animate(.enter) { page = next }
            opening = Task { [weak self] in
                guard let stage = await self?.stage(for: scene) else {
                    if !Task.isCancelled { self?.leave() }
                    return
                }
                guard !Task.isCancelled else { return }
                Motion.animate(.enter) { self?.show(stage) }
            }
        }
        onTurn(next)
    }

    private func show(_ stage: PracticeStage) {
        self.stage = stage
        isReady = true
        arrive()
    }

    private func leave() {
        Diagnostics.note("guide left", area: "guide", ["page": .name(page.rawValue)])
        practice.withoutSheet(onLeave)
    }

    /// Sets the page up: nothing is tried yet.
    private func arrive() {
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

    /// Makes every other page's practice while the lifter reads the first, the
    /// next page's before the rest, so Next has nothing to wait for.
    func prepareRest() async {
        let index = pages.firstIndex(of: page) ?? 0
        for page in pages[index...] + pages[..<index] {
            guard !Task.isCancelled else { return }
            if let scene = page.scene(author: lifter.ai ?? "") { _ = await stage(for: scene) }
        }
    }

    private func stage(for scene: PracticeStage.Scene) async -> PracticeStage? {
        if let made = stages[scene] { return made }
        let task =
            making[scene] ?? Task { [athlete = lifter.athlete] in await PracticeStage.make(scene, like: athlete) }
        making[scene] = task
        let made = await task.value
        stages[scene] = made
        making[scene] = nil
        return made
    }
}

extension GuideModel {
    /// The first AI connected, by the name the lifter knows it by.
    static func connectedAI(in context: ModelContext) -> String? {
        Profile(context: context).connections().first.map { $0.client == .other ? $0.displayName : $0.client.name }
    }
}
