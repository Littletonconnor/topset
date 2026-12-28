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
/// database, with one floating card saying what to try.
struct GuideFlow: View {
    let athlete: Athlete
    let start: PracticeStart
    /// Closes the practice; true when the lifter goes on to find a program.
    let onLeave: (Bool) -> Void

    @Environment(\.modelContext) private var context
    /// What was tried, for a practice closed half way.
    @AppStorage(PracticeProgress.key) private var tried = ""
    @AppStorage(StarterRow.doneKey) private var starterDone = ""
    @State private var model: GuideModel?
    /// Read once as the practice opens, which can't change it: the last screen redraws as its plates slide on.
    @State private var hasProgram = false

    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            if let model {
                if model.isFinished {
                    finished(model).pageWidth().motionTransition(.fade)
                } else {
                    GuideStageView(model: model).pageWidth()
                }
            }
        }
        .task {
            await begin()
            await model?.prepareRest()
        }
        .onChange(of: model?.tried) { _, pages in
            for page in pages ?? [] { tried = PracticeProgress.adding(page.rawValue, to: tried) }
        }
        .onChange(of: model?.isFinished) { _, isFinished in
            guard isFinished == true else { return }
            // Been through it: Today's card goes, and the next practice starts over.
            tried = ""
            starterDone = StarterRow.adding(.practice, to: starterDone)
        }
    }

    /// Without a program the next thing to do is get one.
    private func finished(_ model: GuideModel) -> some View {
        let plates = model.pages.filter(model.tried.contains).map(\.plate)
        return Group {
            if !hasProgram {
                PracticeDone(
                    "That’s the basics", detail: "Next, get a program with your own lifts and weights.",
                    plates: plates, planned: model.pages.count
                ) {
                    PrimaryButton("Find my program", systemImage: "wand.and.stars") { onLeave(true) }
                    SecondaryButton("Done") { onLeave(false) }
                }
            } else {
                PracticeDone(
                    "That’s the basics", detail: "Your next workout works the same way.", plates: plates,
                    planned: model.pages.count
                ) {
                    PrimaryButton("Done") { onLeave(false) }
                }
            }
        }
    }

    private func begin() async {
        guard model == nil else { return }
        let lifter = GuideModel.Lifter(
            athlete: athlete, ai: GuideModel.connectedAI(in: context) ?? ScreenTour.guideAI, hasRace: start.hasRace)
        let before = Set(PracticeProgress.names(tried).compactMap(GuidePage.init(rawValue:)))
        guard
            let made = await GuideModel.make(
                lifter, startingOn: start.page, tried: before, onLeave: { onLeave(false) })
        else { return onLeave(false) }
        hasProgram = ProgramBook(context: context).activeProgram() != nil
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
        .onChange(of: model.card, initial: true) { _, card in
            model.practice.card = card
            model.keepTried()
        }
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
            HomeScreen(friends: {
                AnyView(
                    FriendsHomeSection(
                        sync: model.stage.sync, onSignIn: {}, onTrackRun: {}, onStartWorkout: {}, onStartDay: { _ in }))
            }) {
                route in
                if case .review = route { model.openSheet() }
            }
            .sheet(isPresented: $model.showsSheet) { sheet }
            .environment(\.friendLiftLink, AppTabs.friendLiftLink)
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
                AnyView(ExerciseScreen(exerciseID: exerciseID).environment(\.addFriendsLink, nil))
            case .ask, .askSession, .review, .share, .countsFor:
                AnyView(EmptyView())
            }
        }
    }
}
