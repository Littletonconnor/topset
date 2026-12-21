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
    /// One of the AI's saved reports.
    case report(id: String)
    /// The History tab, from the Calendar and Consistency widgets.
    case history
    /// One day's lifts ("2026-12-21"), from Today's card once the day is done.
    case day(key: String, date: Date)
    /// Body weight, measurements and photos, from the Bodyweight widget.
    case body
    /// The finished program again, from next Monday.
    case startAgain
    /// A week's check-in: goals, highlights and, in a block's last week, the next block.
    case checkIn(WeeklyCheckIn)
    /// A new program: built for the lifter, built by them, copied from one they had, or asked of their AI.
    case newProgram(NewProgram)

    public enum NewProgram: Equatable, Sendable {
        /// Build it for me, from the lifter's answers.
        case forMe
        case build
        case copy
        case ask
    }
}

/// Home (the Today tab), as a summary like Apple's Health: this week's
/// days at the top, lifted against planned; Today's card with the day's
/// lifts and its one blue button, in view without scrolling; a check-in or
/// an AI's draft waiting for the lifter; Highlights, which Topset writes from the
/// log and a connected AI adds findings to; Friends; then Pinned, the charts the
/// lifter chose, in a list they edit. While a workout runs, the workout bar
/// above the tabs takes the place of Today's card. Home is complete with no
/// AI, no Health and no history: Highlights takes no space with nothing to
/// say, and each pinned chart shows its own empty state.
public struct HomeScreen: View {
    let onRoute: (HomeRoute) -> Void
    let now: Date
    /// Workouts back so far while a signed-in account's history restores; nil otherwise.
    let restoredSoFar: Int?
    /// Friends, between Highlights and Pinned: an invite before the first
    /// friend, then challenges and a row into Friends. `AppFeature` builds it,
    /// since features never import each other.
    let friends: () -> AnyView

    @Environment(\.modelContext) var context
    @Environment(\.openURL) var openURL
    @Query private var running: [Workout]
    @Query var recent: [Workout]
    @Query var stats: [ExerciseStats]
    @Query(ProgramQuery.all()) var programs: [Store.Program]
    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    @Query private var health: [BodyMetric]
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
    /// Worked out when the data changes, never in `body`.
    @State var today = HomeToday.noProgram
    /// What this week changed about today's session, and why.
    @State var todayNote: String?
    /// Today's finished training, for Today's card once the day is done.
    @State var doneToday: DoneToday?
    @State var stacked: [HomeInsight] = []
    @State var pinned: [String: HomeInsight] = [:]
    /// The layout's items, decoded once each time the layout is saved.
    @State var items: [HomeItemRecord] = []
    /// This week's days lifted against planned, for the week card.
    @State var week = WeekPlan(data: HomeData())
    /// What Topset noticed in the log, for Highlights.
    @State var highlights: [HomeHighlight] = []
    /// Each of today's lifts' next load from the lifter's own sets, for Today's lineup.
    @State var loads: [String: Double] = [:]
    /// The set to beat today, under its lift in Today's lineup.
    @State var beat: TodayLineup.Beat?
    /// A lighter week to offer after two lifts stalled this week.
    @State var deload: EarlyDeload?
    /// Last week's check-in until it is opened, or the block's last week's, which holds the next block.
    @State var checkIn: WeeklyCheckIn?
    /// Set when a block check-in is answered, so the card leaves.
    @AppStorage(BlockReviewer.answeredAtKey) var checkInAnsweredAt = 0.0
    /// Set when a check-in is opened, so its card leaves.
    @AppStorage(CheckInBuilder.openedAtKey) var checkInOpenedAt = 0.0
    /// A finding the lifter just cleared, off Home until its Undo goes.
    @State var clearing = PendingClear()
    @Environment(\.scenePhase) private var scenePhase
    @State var toast: ToastMessage?
    private let connectivity = Connectivity.shared

    public init(
        now: Date = .now, offersHealth _: Bool = false, restoredSoFar: Int? = nil,
        friends: @escaping () -> AnyView = { AnyView(EmptyView()) },
        onRoute: @escaping (HomeRoute) -> Void
    ) {
        self.now = now
        self.restoredSoFar = restoredSoFar
        self.friends = friends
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
                WeekStrip(week: week) { onRoute(.history) }
            }
            if connectivity.isOffline { offlineLine }
            if let restoredSoFar { restoringLine(restoredSoFar) }
            // While a workout runs, the bar above the tabs is the way back to it,
            // so Home leaves out Today's card rather than say the same thing twice.
            // Right under the week, so its Start sits above the tab bar on
            // first sight whatever check-ins and drafts wait below it.
            if built, running.isEmpty { todayCard }
            offers
            ForEach(proposals.filter { $0.isPending(now: now) }) { proposal in
                DraftCard(proposal: proposal) { onRoute(.review(proposalID: proposal.id)) }
            }
            if built { sections }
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
            .toast($toast) { commitClearing() }
            .onDisappear {
                commitClearing()
                toast = nil
            }
            // Backgrounded or closed before the toast went: the clear still counts.
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { commitClearing() }
            }
            .navigationTitle("Today")
            .navigationSubtitle(Text(now, format: .dateTime.weekday(.wide).month(.wide).day()))
            .toolbar { ToolbarItemGroup(placement: .topBarTrailing) { headerButtons } }
            .task(id: rebuildKey) { await rebuild() }
            .onChange(of: insightKey, initial: true) { sortInsights() }
            .onChange(of: layouts.first?.updatedAt, initial: true) {
                items = HomeStarter.withoutRetired(layouts.first?.items ?? [])
                highlights = HomeHighlight.from(data, size: monthChallengeSize)
            }
            .sheet(item: $sheet) { content(for: $0) }
        }
    }

    @ViewBuilder
    private var headerButtons: some View {
        MoreMenu {
            Button("Edit Pinned", systemImage: "pin") { sheet = .editPinned }
            Button("Your AI on Today", systemImage: "sparkles") { sheet = .aiSettings }
        }
    }

    private var todayCard: some View {
        TodayCard(
            today: today, note: todayNote, week: data.program.map { (now: $0.week, of: $0.weeks) },
            hasAI: !connections.isEmpty, loads: loads, beat: beat, done: doneToday, onRoute: onRoute
        )
        .zoomSource(HomeRoute.startWorkout.zoomID)
    }

    var activeProgram: Store.Program? { programs.first { $0.status == .active } }

    /// Changes whenever anything a widget draws does.
    private var rebuildKey: [String] {
        var key: [String] = recent.map { "\($0.id):\($0.rev)" }
        key += stats.map(Self.statsKey)
        key += programs.map { "\($0.id):\($0.current?.number ?? 0):\($0.status):\($0.startedOn)" }
        // A rest day, moved day or lighter day, made or undone, changes today's card.
        key += activeProgram?.overrides.filter(\.isActive).map(\.id).sorted() ?? []
        key += health.map { "\($0.externalID):\($0.updatedAt.timeIntervalSince1970)" }
        key += goals.map { "\($0.id):\($0.status.rawValue)" }
        key.append("\(insights.isEmpty)")
        key.append("\(checkInAnsweredAt)")
        key.append("\(checkInOpenedAt)")
        return key
    }

    /// A lift's best and its stall, so a new record or a stalled lift rebuilds Home.
    private static func statsKey(_ stats: ExerciseStats) -> String {
        let best = stats.bestAt?.timeIntervalSince1970 ?? 0
        let stalled = stats.stalledAt?.timeIntervalSince1970 ?? 0
        let answered = stats.stallAnsweredAt?.timeIntervalSince1970 ?? 0
        return "\(stats.exerciseID):\(best):\(stalled):\(answered)"
    }

    /// Changes whenever an insight's place on Home does.
    private var insightKey: [String] {
        insights.map { "\($0.id):\($0.status.rawValue):\($0.pinned):\($0.hiddenUntil?.timeIntervalSince1970 ?? 0)" }
    }
}

/// Home's quiet status lines, above Today's card.
extension HomeScreen {
    /// While a returning lifter's workouts come back from their account.
    func restoringLine(_ count: Int) -> some View {
        Group {
            if count == 0 {
                Label("Restoring your workouts", systemImage: "arrow.down")
            } else {
                Label("Restoring your workouts · \(count) so far", systemImage: "arrow.down")
            }
        }
        .font(.topsetFootnote)
        .foregroundStyle(Palette.ink2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.s1)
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
        case .startWorkout, .startDay: "home-today"
        case .exercise(let id): "home-exercise-\(id)"
        case .body: "home-body"
        default: nil
        }
    }
}
