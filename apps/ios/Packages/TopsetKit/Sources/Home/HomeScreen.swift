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
    case resumeWorkout
    case programs
    /// Today's day from the active program.
    case startDay(ProgramDay)
    /// An AI's draft, on its review screen.
    case review(proposalID: String)
    /// An exercise's history and chart.
    case exercise(id: String)
    /// Apple Health's permission sheet.
    case connectHealth
    /// Connect your AI's three screens.
    case connectAI
    /// One of the AI's saved reports.
    case report(id: String)
    /// The History tab, from the Calendar and Consistency widgets.
    case history
}

/// Home, in three layers with three owners. Today's card (Topset) is pinned
/// above the tab bar with the one blue button. The lifter's widgets fill a
/// two-column grid they arrange like the iPhone Home Screen. Their connected
/// AI's findings land in one AI stack the lifter places. Home is complete
/// with no AI, no Health and no history: each widget shows its own empty state.
public struct HomeScreen: View {
    let onRoute: (HomeRoute) -> Void
    let now: Date

    @Environment(\.modelContext) var context
    @Environment(\.openURL) var openURL
    @Query private var running: [Workout]
    @Query var recent: [Workout]
    @Query private var stats: [ExerciseStats]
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
    @State var data = HomeData()
    @State var built = false
    @State var editing = false
    @State var sheet: HomeSheet?
    /// Worked out when the data changes, never in `body`.
    @State var today = HomeToday.noProgram
    @State var stacked: [HomeInsight] = []
    @State var pinned: [String: HomeInsight] = [:]
    /// The layout's items, decoded once each time the layout is saved.
    @State var items: [HomeItemRecord] = []

    public init(now: Date = .now, offersHealth _: Bool = false, onRoute: @escaping (HomeRoute) -> Void) {
        self.now = now
        self.onRoute = onRoute
        let twelveWeeks = DateInterval(start: now.addingTimeInterval(-84 * 86_400), end: now.addingTimeInterval(86_400))
        _running = Query(WorkoutQuery.inProgress())
        _recent = Query(WorkoutQuery.completed(in: twelveWeeks))
        _health = Query(HomeData.healthDays(endingOn: now))
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s5) {
                    header
                    ForEach(proposals.filter { $0.isPending(now: now) }) { proposal in
                        DraftCard(proposal: proposal) { onRoute(.review(proposalID: proposal.id)) }
                    }
                    if let workout = running.first { ThisWorkoutList(workout: workout) }
                    if built { grid }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .safeAreaBar(edge: .bottom) { if built, !editing { todayCard } }
            .task(id: rebuildKey) { await rebuild() }
            .onChange(of: insightKey, initial: true) { sortInsights() }
            .onChange(of: layouts.first?.updatedAt, initial: true) { items = layouts.first?.items ?? [] }
            .sheet(item: $sheet) { content(for: $0) }
        }
    }

    private var header: some View {
        HStack(alignment: .lastTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(now, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.topsetCallout).foregroundStyle(Palette.ink2)
                Text("Today").font(.topsetLargeTitle).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            }
            Spacer()
            headerButtons
        }
        .padding(.top, Space.s4)
    }

    @ViewBuilder
    private var headerButtons: some View {
        if editing {
            Button("Add a widget", systemImage: "plus") { sheet = .gallery }.labelStyle(.iconOnly)
                .buttonStyle(.glass)
            Button("Done") { editing = false }.buttonStyle(.glassProminent)
        } else {
            Menu("More", systemImage: "ellipsis") {
                Button("Edit Home", systemImage: "square.grid.2x2") { editing = true }
                Button("Add a widget", systemImage: "plus") { sheet = .gallery }
                Button("Your AI on Home", systemImage: "sparkles") { sheet = .aiSettings }
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.glass)
        }
    }

    private var todayCard: some View {
        TodayCard(
            today: today, running: running.first, week: data.program.map { (now: $0.week, of: $0.weeks) },
            hasAI: !connections.isEmpty, onRoute: onRoute)
    }

    var activeProgram: Store.Program? { programs.first { $0.status == .active } }

    /// Changes whenever anything a widget draws does.
    private var rebuildKey: [String] {
        recent.map { "\($0.id):\($0.rev)" } + stats.map { "\($0.exerciseID):\($0.bestAt?.timeIntervalSince1970 ?? 0)" }
            + programs.map { "\($0.id):\($0.current?.number ?? 0):\($0.status)" }
            + health.map { "\($0.externalID):\($0.updatedAt.timeIntervalSince1970)" }
            + goals.map { "\($0.id):\($0.status.rawValue)" } + ["\(insights.isEmpty)"]
    }

    /// Changes whenever an insight's place on Home does.
    private var insightKey: [String] {
        insights.map { "\($0.id):\($0.status.rawValue):\($0.pinned):\($0.hiddenUntil?.timeIntervalSince1970 ?? 0)" }
    }
}

#Preview {
    HomeScreen { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
