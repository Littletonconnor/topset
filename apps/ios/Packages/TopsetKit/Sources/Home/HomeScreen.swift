import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Home (the Today tab), as a summary like Apple's Health: this week's
/// days at the top, lifted against planned; Today's card with the day's
/// lifts and its one blue button, in view without scrolling. Before there is
/// anything to start, Get set up stands above them. Under Today's card, three
/// titled sections, always in this order: Waiting on you, everything that
/// needs an answer; Friends; and Your progress, last, this week's news and the
/// numbers the lifter pinned, three cards with the rest behind See all. A
/// section with nothing to say isn't there, so Home is complete with no AI, no
/// friends, no Health and no history. While a workout runs, the workout bar above the tabs
/// takes the place of Today's card.
public struct HomeScreen: View {
    let onRoute: (HomeRoute) -> Void
    let now: Date
    /// Workouts back so far while a signed-in account's history restores; nil otherwise.
    let restoredSoFar: Int?
    /// The account's session has ended on this phone, so nothing new reaches it.
    let needsSignIn: Bool
    /// Friends, above Your progress. `AppFeature` builds it, since features never
    /// import each other.
    let friends: () -> AnyView
    /// Hands Home's list what friends are waiting on the lifter for: a challenge to
    /// answer, one just over, a run together. It opens each one itself.
    let waitingFriends: (_ list: @escaping ([WaitingItem]) -> AnyView) -> AnyView

    @Environment(\.modelContext) var context
    @Environment(\.openURL) var openURL
    @Environment(\.pageTimer) var pageTimer
    @Query var running: [Workout]
    @Query var recent: [Workout]
    @Query var stats: [ExerciseStats]
    @Query(ProgramQuery.all()) var programs: [Store.Program]
    @Query(ProgramQuery.pendingProposals()) var proposals: [Proposal]
    /// The day of sleep, HRV or weight saved last: a new one means Home's numbers may have moved.
    @Query(HomeData.latestHealth()) var latestHealth: [BodyMetric]
    @Query var goals: [LifterGoal]
    @Query(sort: \HomeInsight.updatedAt, order: .reverse) var insights: [HomeInsight]
    @Query var layouts: [HomeLayoutState]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) var connections: [AIConnection]
    @Query var athletes: [Athlete]
    @Query var friendsStates: [FriendsState]
    @State var data = HomeData()
    @State var built = false
    /// How long Today took to show, for one note a launch.
    @State var opened = Stopwatch()
    /// What each of Today's reads was last worked out from.
    @State var marks = HomeMarks()
    @State var sheet: HomeSheet?
    /// Your progress on Today, and What changed behind See all: worked out when
    /// what they draw changes, never in `body`.
    @State var progressCards: [ProgressItem] = []
    @State var changes: [ProgressItem] = []
    /// Your progress is open, from See all.
    @State var showsProgress = false
    /// Worked out when the data changes, never in `body`.
    @State var today = HomeToday.noProgram
    /// What this week changed about today's session, and why.
    @State var todayNote: String?
    @State var stacked: [HomeInsight] = []
    @State var pinned: [String: HomeInsight] = [:]
    /// The layout's items, decoded once each time the layout is saved.
    @State var items: [HomeItemRecord] = []
    /// This week's days lifted against planned, for the week card.
    @State var week = WeekPlan(data: HomeData())
    /// What Topset noticed in the log, for Your progress.
    @State var highlights: [HomeHighlight] = []
    /// The workout to come as it would open: this week's sets and each lift's starting load.
    @State var opening: OpeningDay?
    /// The times today's workout can be cut to, the one picked, and the workout it leaves.
    @State var short = ShortState()
    /// The time picked, kept so Today is as short when the app comes back.
    @AppStorage(ShortState.Pick.key) var shortPick: Data?
    /// The workout the lifter asked to do in full after time away, "day/2026-12-28".
    @AppStorage(HomeScreen.wholeDayKey) var wholeDay = ""
    /// This week's plates, for the bar on Today's card.
    @State var bar: FinishWeek?
    /// The set to beat today, under its lift in Today's lineup.
    @State var beat: TodayLineup.Beat?
    /// A lighter week to offer after two lifts stalled this week.
    @State var deload: EarlyDeload?
    /// A workout missed this week, and what to do about it.
    @State var missed: MissedDay?
    /// A week missed while the lifter was away, until they say which week to go on from.
    @State var timeOff = TimeOffAsk()
    /// A leg day too close to a long run, and where it could go.
    @State var legs: LegsAfterRun?
    /// Last week's check-in until it is opened, or the block's last week's, which holds the next block.
    @State var checkIn: WeeklyCheckIn?
    /// A muscle whose six weeks of extra sets are over, until the lifter says what comes next.
    @State var bringUp: BringUpRun?
    /// A body weight pace that is off, a goal that is over, or the offer of one.
    @State var weight: WeightAsk?
    /// A lift that hurt a week ago, until the lifter says whether it's better.
    @State var sore: SoreLift?
    /// The build-up to a max day under way, and whether to ask about moving it.
    @State var maxDay: MaxDayRun?
    @State var maxDayAsk: MaxDayAsk?
    /// Set when that starts, moves or ends, so Today follows.
    @AppStorage(MaxDayRun.changedAtKey) var maxDayChangedAt = 0.0
    /// When the lifter usually starts, while Today asks whether to remind them.
    @State var reminderAsk: UsualStart?
    /// The number of sets a muscle did best on, when the program is on another.
    @State var ownSets: OwnSetsFind?
    /// When the lifter last answered that, so its row leaves Today.
    @AppStorage(OwnSetsMemory.changedAtKey) var ownSetsChangedAt = 0.0
    /// Maxes ready to step up, in a program written in percents.
    @State var maxSteps: MaxSteps?
    /// The last stretch the lifter kept their maxes after, so its row leaves Today.
    @AppStorage(MaxSteps.answeredKey) var maxStepsAnswered = ""
    /// Set when a what’s-next answer is saved, so its row leaves.
    @AppStorage(BlockReviewer.answeredAtKey) var checkInAnsweredAt = 0.0
    /// Set when a check-in is opened, so its card leaves.
    @AppStorage(CheckInBuilder.openedAtKey) var checkInOpenedAt = 0.0
    /// Set when a weight goal starts or its pace is answered, so its row leaves.
    @AppStorage(WeightGoal.changedAtKey) var weightChangedAt = 0.0
    /// Set when a lift goes on hold or comes back, so its row leaves.
    @AppStorage(SoreLift.changedAtKey) var soreChangedAt = 0.0
    /// Which of Get set up's cards a new lifter has done or hidden.
    @AppStorage(StarterRow.doneKey) var starterDone = ""
    /// What was tried in a practice closed half way.
    @AppStorage(PracticeProgress.key) var practiceTried = ""
    /// The recaps opened so far, whose cards have left Your progress.
    @AppStorage(RecapOffer.openedKey) var recapsOpened = ""
    /// A finding the lifter just cleared, off Home until its Undo goes.
    @State var clearing = PendingClear()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) var typeSize
    @Environment(\.practice) var practice
    @State var toast: ToastMessage?
    private let connectivity = Connectivity.shared

    public init(
        now: Date = .now, offersHealth _: Bool = false, restoredSoFar: Int? = nil, needsSignIn: Bool = false,
        friends: @escaping () -> AnyView = { AnyView(EmptyView()) },
        waitingFriends: @escaping (@escaping ([WaitingItem]) -> AnyView) -> AnyView = { $0([]) },
        onRoute: @escaping (HomeRoute) -> Void
    ) {
        self.now = now
        self.restoredSoFar = restoredSoFar
        self.needsSignIn = needsSignIn
        self.friends = friends
        self.waitingFriends = waitingFriends
        self.onRoute = onRoute
        let twelveWeeks = DateInterval(start: now.addingTimeInterval(-84 * 86_400), end: now.addingTimeInterval(86_400))
        _running = Query(WorkoutQuery.inProgress())
        _recent = Query(WorkoutQuery.completed(in: twelveWeeks))
    }

    /// Today's cards, top to bottom, exactly the phone's width.
    private var page: some View {
        VStack(alignment: .leading, spacing: Space.s5) {
            if starterLeads { starter }
            if built {
                WeekStrip(week: week) { onRoute(.calendar) }
            }
            if connectivity.isOffline { offlineLine }
            if let restoredSoFar { restoringLine(restoredSoFar) }
            // While a workout runs, the bar above the tabs is the way back to it,
            // so Home leaves out Today's card rather than say the same thing twice.
            // Right under the week, so its Start sits above the tab bar on
            // first sight whatever check-ins and drafts wait below it.
            if built, running.isEmpty { mainCard }
            waitingFriends { theirs in AnyView(WaitingSection(items: waiting + theirs)) }
            if !starterLeads { starter }
            if built {
                friends()
                progress
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.top, Space.s2)
        .padding(.bottom, Space.s6)
        // Exactly the phone's width, so no part can make the page slide sideways.
        .containerRelativeFrame(.horizontal, alignment: .leading)
    }

    public var body: some View {
        // Read here, not in the destination's closure, so an open page keeps up with the log.
        let progressScreen = self.progressScreen
        NavigationStack {
            ScrollView {
                page
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .swipeContainer()
            .background(Palette.bg)
            // Solid under the bar once scrolled, so cards never show through the title.
            .scrollEdgeEffectStyle(.hard, for: .top)
            .toast($toast) { commitClearing() }
            .safeAreaBar(edge: .bottom) { pinnedStart }
            .aboveGuideCard()
            .onDisappear {
                commitClearing()
                toast = nil
            }
            // Backgrounded or closed before the toast went: the clear still counts.
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { commitClearing() }
            }
            .navigationDestination(isPresented: $showsProgress) {
                progressScreen.timed(as: .progress).toast($toast) { commitClearing() }
                    .onDisappear {
                        commitClearing()
                        toast = nil
                    }
            }
            .navigationTitle("Today")
            .navigationSubtitle(Text(now, format: .dateTime.weekday(.wide).month(.wide).day()))
            .toolbar { ToolbarItemGroup(placement: .topBarTrailing) { headerButtons } }
            .task(id: rebuildKey) { await once(\.rebuild, for: rebuildKey) { await rebuild() } }
            .task(id: ownSetsKey) { await once(\.ownSets, for: ownSetsKey) { await readOwnSets() } }
            .task(id: maxStepsKey) { await once(\.maxSteps, for: maxStepsKey) { await readMaxSteps() } }
            .onChange(of: recapsOpened) { highlights = found() }
            .onChange(of: progressKey) { arrangeProgress() }
            .onChange(of: insightKey, initial: true) { sortInsights() }
            .onChange(of: layouts.first?.updatedAt, initial: true) {
                items = layouts.first?.items ?? []
            }
        }
        // On the stack, so Your progress opens the same sheets Today does.
        .sheet(item: $sheet) { content(for: $0) }
    }
}

#Preview {
    HomeScreen { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}

extension HomeRoute {
    /// The card on Today this route zooms out of: Start zooms from Today's
    /// card into the live workout, a lift's widget into its history, the
    /// Bodyweight widget into Body. The rest switch tabs or slide.
    public var zoomID: String? {
        switch self {
        case .startWorkout, .startDay, .doAgain, .startMaxDay: "home-today"
        case .exercise(let id): "home-exercise-\(id)"
        case .body: "home-body"
        default: nil
        }
    }
}
