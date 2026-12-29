import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Home (the Today tab), always in this order so a lifter learns where things
/// are: this week's days, lifted against planned; Waiting on you, only while
/// something needs an answer; Train, with the program's workout or a way to
/// start one; and Friends. Get set up stands above the way to start until there is a
/// program, and under Today's card after. A section with nothing to say isn't
/// there, so Home is complete with no AI, no friends, no Health and no
/// history. How training is going lives in History. While a workout runs, the
/// workout bar above the tabs takes the place of Today's card.
public struct HomeScreen: View {
    let onRoute: (HomeRoute) -> Void
    let now: Date
    /// Workouts back so far while a signed-in account's history restores; nil otherwise.
    let restoredSoFar: Int?
    /// The account's session has ended on this phone, so nothing new reaches it.
    let needsSignIn: Bool
    /// Friends, last on the page. `AppFeature` builds it, since features never
    /// import each other.
    let friends: () -> AnyView
    /// Hands Home's list what friends are waiting on the lifter for: a challenge to
    /// answer, one just over, a run together. It opens each one itself.
    let waitingFriends: (_ list: @escaping ([WaitingItem]) -> AnyView) -> AnyView

    @Environment(\.modelContext) var context
    @Environment(\.pageTimer) var pageTimer
    @Query var running: [Workout]
    @Query var recent: [Workout]
    @Query var stats: [ExerciseStats]
    @Query(ProgramQuery.all()) var programs: [Store.Program]
    @Query(ProgramQuery.pendingProposals()) var proposals: [Proposal]
    /// The day of sleep, HRV or weight saved last: a new one may change how the week went.
    @Query(HomeData.latestHealth()) var latestHealth: [BodyMetric]
    @Query var goals: [LifterGoal]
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
    /// Where the screen's room for the page ends, above the tab bar.
    @State var pageBottom = CGFloat.infinity
    /// Today's Start is still below what the lifter sees, so one is held in reach.
    @State var startIsBelow = false
    /// Worked out when the data changes, never in `body`.
    @State var today = HomeToday.noProgram
    /// What this week changed about today's session, and why.
    @State var todayNote: String?
    /// This week's days lifted against planned, for the week card.
    @State var week = WeekPlan(data: HomeData())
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
    /// A workout missed this week, and what to do about it.
    @State var missed: MissedDay?
    /// A week missed while the lifter was away, until they say which week to go on from.
    @State var timeOff = TimeOffAsk()
    /// A leg day too close to a long run, and where it could go.
    @State var legs: LegsAfterRun?
    /// Last week's check-in until it is opened, or the block's last week's, which holds the next block.
    @State var checkIn: WeeklyCheckIn?
    /// A lift that hurt a week ago, until the lifter says whether it's better.
    @State var sore: SoreLift?
    /// The build-up to a max day under way, and whether to ask about moving it.
    @State var maxDay: MaxDayRun?
    @State var maxDayAsk: MaxDayAsk?
    /// Set when that starts, moves or ends, so Today follows.
    @AppStorage(MaxDayRun.changedAtKey) var maxDayChangedAt = 0.0
    /// When the lifter usually starts, while Today asks whether to remind them.
    @State var reminderAsk: UsualStart?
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
    @Environment(\.dynamicTypeSize) var typeSize
    @Environment(\.practice) var practice
    @Environment(\.openURL) var openURL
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
            if built {
                WeekStrip(week: week) { onRoute(.calendar) }
            }
            if connectivity.isOffline { offlineLine }
            if let restoredSoFar { restoringLine(restoredSoFar) }
            waitingFriends { theirs in AnyView(WaitingSection(items: waiting + theirs)) }
            if starterLeads { starter }
            // While a workout runs, the bar above the tabs is the way back to it,
            // so Home leaves out Today's card rather than say the same thing twice.
            if built, running.isEmpty { TitledSection("Train") { mainCard } }
            if !starterLeads { starter }
            if built { friends() }
        }
        .padding(.horizontal, Space.s4)
        .padding(.top, Space.s2)
        .padding(.bottom, Space.s6)
        // Exactly the phone's width, so no part can make the page slide sideways.
        .containerRelativeFrame(.horizontal, alignment: .leading)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                page
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .swipeContainer()
            .background(Palette.bg)
            // Solid under the bar once scrolled, so cards never show through the title.
            .scrollEdgeEffectStyle(.hard, for: .top)
            .onGeometryChange(for: CGFloat.self) {
                $0.frame(in: .global).maxY
            } action: {
                pageBottom = $0
            }
            .toast($toast)
            .safeAreaBar(edge: .bottom) { pinnedStart }
            .aboveGuideCard()
            .onDisappear { toast = nil }
            .navigationTitle("Today")
            .navigationSubtitle(Text(now, format: .dateTime.weekday(.wide).month(.wide).day()))
            .toolbar { ToolbarItemGroup(placement: .topBarTrailing) { headerButtons } }
            .task(id: rebuildKey) { await once(\.rebuild, for: rebuildKey) { await rebuild() } }
        }
        .sheet(item: $sheet) { content(for: $0) }
    }
}

#Preview {
    HomeScreen { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}

extension HomeRoute {
    /// The card on Today this route zooms out of: Start zooms from Today's
    /// card into the live workout. The rest switch tabs or slide.
    public var zoomID: String? {
        switch self {
        case .startWorkout, .startDay, .doAgain, .startMaxDay: "home-today"
        default: nil
        }
    }
}
