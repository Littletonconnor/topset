import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Where Home asks to go. Features never import each other, so Home names a
/// destination and `AppFeature` decides what opens.
public enum HomeRoute: Equatable, Sendable {
    case startWorkout
    case programs
    /// Today's day from the active program.
    case startDay(ProgramDay)
    /// A past workout's lifts again, at today's weights.
    case doAgain(workoutID: String)
    /// The program goes on after a break, from the week it was left in.
    case pickUp
    /// The program from week 1 again, starting today.
    case startFresh
    /// An AI's draft, on its review screen.
    case review(proposalID: String)
    /// An exercise's history and chart.
    case exercise(id: String)
    /// An exercise's history opened on one day ("2026-12-14"), that day's sets first.
    case exerciseDay(id: String, day: String)
    /// Apple Health's permission sheet.
    case connectHealth
    /// Connect your AI's three screens.
    case connectAI
    /// The guide's practice pages.
    case practice
    /// Bring workouts from another app.
    case importHistory
    /// The gym suggested weights snap to.
    case gym
    /// One of the AI's saved reports.
    case report(id: String)
    /// The History tab: every lift.
    case history
    /// History's calendar on this month, from the week, your month's challenge and the Calendar and Consistency widgets.
    case calendar
    /// Track a run, a class or any other cardio.
    case trackRun
    /// Body weight, measurements and photos, from the Bodyweight widget.
    case body
    /// The finished program again, from next Monday.
    case startAgain
    /// How a finished week of the running program went, on its page.
    case week(Int)
    /// The one thing holding the lifter back after last week, with its fix.
    case coach(WeeklyCheckIn)
    /// "What's next?", in the program's last week.
    case whatsNext(WeeklyCheckIn)
    /// What six weeks of extra sets did for a muscle, and what comes next.
    case bringUp(programID: String)
    /// A finished month's or year's recap.
    case recap(RecapPeriod)
    /// A new program: found for the lifter, or asked of their AI.
    case newProgram(NewProgram)

    public enum NewProgram: Equatable, Sendable {
        /// Find my program: two questions, then a ready-made one.
        case forMe
        case ask
    }
}

/// Home (the Today tab), as a summary like Apple's Health: this week's
/// days at the top, lifted against planned; Today's card with the day's
/// lifts and its one blue button, in view without scrolling. Under it, three
/// titled sections, always in this order: Waiting on you, everything that
/// needs an answer; Your progress, this week's news and the numbers the lifter
/// pinned, three rows with the rest behind See all; and Friends, last. A
/// section with nothing to say isn't there, so Home is complete with no AI, no
/// Health and no history. While a workout runs, the workout bar above the tabs
/// takes the place of Today's card.
public struct HomeScreen: View {
    let onRoute: (HomeRoute) -> Void
    let now: Date
    /// Workouts back so far while a signed-in account's history restores; nil otherwise.
    let restoredSoFar: Int?
    /// Friends, the last section. `AppFeature` builds it, since features never
    /// import each other.
    let friends: () -> AnyView
    /// Hands Home's list what friends are waiting on the lifter for: a challenge to
    /// answer, one just over, a run together. It opens each one itself.
    let waitingFriends: (_ list: @escaping ([WaitingItem]) -> AnyView) -> AnyView

    @Environment(\.modelContext) var context
    @Environment(\.openURL) var openURL
    @Query var running: [Workout]
    @Query var recent: [Workout]
    @Query var stats: [ExerciseStats]
    @Query(ProgramQuery.all()) var programs: [Store.Program]
    @Query(ProgramQuery.pendingProposals()) var proposals: [Proposal]
    @Query var health: [BodyMetric]
    @Query var goals: [LifterGoal]
    @Query(sort: \HomeInsight.updatedAt, order: .reverse) var insights: [HomeInsight]
    @Query var layouts: [HomeLayoutState]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) var connections: [AIConnection]
    @Query var athletes: [Athlete]
    /// The day Topset last added a widget on its own: at most one a day.
    @AppStorage("home.autoAddedOn") var autoAddedOn = ""
    /// Your month's challenge size, picked from its row's menu.
    @AppStorage("home.monthChallenge.size") var monthSize = MonthChallenge.Size.challenging.rawValue
    @State var data = HomeData()
    @State var built = false
    @State var sheet: HomeSheet?
    /// Your progress on Today, and What changed behind See all: worked out when
    /// what they draw changes, never in `body`.
    @State var progressRows: [ProgressItem] = []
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
    /// This week's plates, for the bar on Today's card.
    @State var bar: FinishWeek?
    /// The set to beat today, under its lift in Today's lineup.
    @State var beat: TodayLineup.Beat?
    /// A lighter week to offer after two lifts stalled this week.
    @State var deload: EarlyDeload?
    /// Last week's check-in until it is opened, or the block's last week's, which holds the next block.
    @State var checkIn: WeeklyCheckIn?
    /// A muscle whose six weeks of extra sets are over, until the lifter says what comes next.
    @State var bringUp: BringUpRun?
    /// Set when a what’s-next answer is saved, so its row leaves.
    @AppStorage(BlockReviewer.answeredAtKey) var checkInAnsweredAt = 0.0
    /// Set when a check-in is opened, so its card leaves.
    @AppStorage(CheckInBuilder.openedAtKey) var checkInOpenedAt = 0.0
    /// What a new lifter has done of Today's offers under the workout.
    @AppStorage(StarterRow.doneKey) var starterDone = ""
    /// The recaps opened so far, whose rows have left Your progress.
    @AppStorage(RecapOffer.openedKey) var recapsOpened = ""
    /// A finding the lifter just cleared, off Home until its Undo goes.
    @State var clearing = PendingClear()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) var typeSize
    @Environment(\.practice) var practice
    @State var toast: ToastMessage?
    private let connectivity = Connectivity.shared

    public init(
        now: Date = .now, offersHealth _: Bool = false, restoredSoFar: Int? = nil,
        friends: @escaping () -> AnyView = { AnyView(EmptyView()) },
        waitingFriends: @escaping (@escaping ([WaitingItem]) -> AnyView) -> AnyView = { $0([]) },
        onRoute: @escaping (HomeRoute) -> Void
    ) {
        self.now = now
        self.restoredSoFar = restoredSoFar
        self.friends = friends
        self.waitingFriends = waitingFriends
        self.onRoute = onRoute
        let twelveWeeks = DateInterval(start: now.addingTimeInterval(-84 * 86_400), end: now.addingTimeInterval(86_400))
        _running = Query(WorkoutQuery.inProgress())
        _recent = Query(WorkoutQuery.completed(in: twelveWeeks))
        _health = Query(HomeData.healthDays(endingOn: now))
    }

    /// Today's cards, top to bottom, exactly the phone's width.
    private var page: some View {
        VStack(alignment: .leading, spacing: Space.s5) {
            if built {
                WeekStrip(week: week) { onRoute(.calendar) }
            }
            if connectivity.isOffline { offlineLine }
            if let restoredSoFar { restoringLine(restoredSoFar) }
            // While a workout runs, the bar above the tabs is the way back to it,
            // so Home leaves out Today's card rather than say the same thing twice.
            // Right under the week, so its Start sits above the tab bar on
            // first sight whatever check-ins and drafts wait below it.
            if built, running.isEmpty { todayCard }
            waitingFriends { theirs in AnyView(WaitingSection(items: waiting + theirs)) }
            starter
            if built {
                progress
                friends()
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
                progressScreen.toast($toast) { commitClearing() }
                    .onDisappear {
                        commitClearing()
                        toast = nil
                    }
            }
            .navigationTitle("Today")
            .navigationSubtitle(Text(now, format: .dateTime.weekday(.wide).month(.wide).day()))
            .toolbar { ToolbarItemGroup(placement: .topBarTrailing) { headerButtons } }
            .task(id: rebuildKey) { await rebuild() }
            .onChange(of: recapsOpened) { highlights = found() }
            .onChange(of: progressKey) { arrangeProgress() }
            .onChange(of: insightKey, initial: true) { sortInsights() }
            .onChange(of: layouts.first?.updatedAt, initial: true) {
                items = HomeStarter.withoutRetired(layouts.first?.items ?? [])
            }
        }
        // On the stack, so Your progress opens the same sheets Today does.
        .sheet(item: $sheet) { content(for: $0) }
    }

    @ViewBuilder
    private var headerButtons: some View {
        MoreMenu {
            Button("Cardio", systemImage: "figure.mixed.cardio") { onRoute(.trackRun) }
            Button("Edit Pinned", systemImage: "pin") { sheet = .editPinned }
            if !connections.isEmpty {
                Button("Your AI on Today", systemImage: "sparkles") { sheet = .aiSettings }
            }
        }
    }

    private var todayCard: some View {
        TodayCard(
            today: today, note: todayNote, week: data.program.map { (now: $0.week, of: $0.weeks) },
            hasAI: !connections.isEmpty, opening: opening, beat: beat, bar: bar, onRoute: onRoute
        )
        .zoomSource(HomeRoute.startWorkout.zoomID)
    }

    var activeProgram: Store.Program? { programs.first { $0.status == .active } }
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
        case .startWorkout, .startDay, .doAgain: "home-today"
        case .exercise(let id): "home-exercise-\(id)"
        case .body: "home-body"
        default: nil
        }
    }
}
