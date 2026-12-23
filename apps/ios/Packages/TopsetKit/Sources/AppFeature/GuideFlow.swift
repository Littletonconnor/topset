import DesignSystem
import Friends
import History
import Home
import Logging
import Programs
import Proposals
import Settings
import Store
import SwiftData
import SwiftUI

/// The practice pages of the guide: the app's own screens on a practice
/// database, with one floating card saying what to try. In place of the tabs
/// the first time, over them when opened again from You.
struct GuideFlow: View {
    let athlete: Athlete
    let start: GuidePage
    /// Opened from You: Close in place of Skip, and no Today page.
    var isReplaying = false
    /// A page came up. `.today` asks for the real tabs.
    var onTurn: (GuidePage) -> Void = { _ in }
    let onLeave: () -> Void

    @Environment(\.modelContext) private var context
    @State private var model: GuideModel?

    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            if let model { GuideStageView(model: model).pageWidth() }
        }
        .task {
            await begin()
            await model?.prepareRest()
        }
    }

    private func begin() async {
        guard model == nil else { return }
        let lifter = GuideModel.Lifter(
            athlete: athlete, ai: GuideModel.connectedAI(in: context) ?? ScreenTour.guideAI, isReplaying: isReplaying)
        guard let made = await GuideModel.make(lifter, startingOn: start, onTurn: onTurn, onLeave: onLeave) else {
            return onLeave()
        }
        model = made
        Diagnostics.note("guide opened", area: "guide", ["page": .name(made.page.rawValue)])
    }
}

/// One stage of the guide with its card, sheet and ring.
private struct GuideStageView: View {
    @Bindable var model: GuideModel

    /// Practice taps on Today's switches and cards are kept apart from the
    /// lifter's own, which live in the standard defaults.
    private static let defaults = UserDefaults(suiteName: "app.topset.practice") ?? .standard

    var body: some View {
        ZStack {
            screen
                .id(ObjectIdentifier(model.stage.container))
                .motionTransition(.fade)
        }
        .guideCard()
        .modelContainer(model.stage.container)
        .defaultAppStorage(Self.defaults)
        .environment(\.practice, model.practice)
        .onChange(of: model.card, initial: true) { _, card in model.practice.card = card }
        .onChange(of: model.target, initial: true) { _, target in model.practice.target = target }
        .task(id: model.isReady ? model.page : nil) {
            // A look at the page first, then its sheet.
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, model.isReady else { return }
            model.openSheet()
        }
    }

    @ViewBuilder
    private var screen: some View {
        if let workout = model.stage.workout {
            WorkoutFlow(
                workout: workout, athlete: model.stage.athlete, links: links, finished: model.stage.result,
                onClose: model.practice.onNext)
        } else {
            HomeScreen(friends: { AnyView(FriendsHomeSection(sync: model.stage.sync, onSignIn: {}, onTrackRun: {})) }) {
                route in
                if case .review = route { model.openSheet() }
            }
            .sheet(isPresented: $model.showsSheet) { sheet }
        }
    }

    @ViewBuilder
    private var sheet: some View {
        if let draftID = model.stage.draftID {
            ProposalReviewScreen(proposalID: draftID) { _ in }.guideCardInSheet()
        } else {
            PracticeRaceSheet(sync: model.stage.sync)
        }
    }

    /// The live workout's links that make sense on practice sets; an AI has nothing to read here.
    private var links: WorkoutLinks {
        WorkoutLinks { link, onSaved in
            switch link {
            case .editFromNowOn(let plan, let slotKey):
                AnyView(FromNowOnSheet(plan: plan, slotKey: slotKey, onSaved: onSaved))
            case .exerciseHistory(let exerciseID):
                AnyView(ExerciseScreen(exerciseID: exerciseID))
            case .ask, .askSession, .review, .share, .countsFor, .cheers, .friendsBar:
                AnyView(EmptyView())
            }
        }
    }
}
