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
    /// Apple Health's permission sheet, for readiness.
    case connectHealth
    /// Connect your AI's three screens, when setup skipped them.
    case connectAI
    /// One of the AI's saved reports.
    case report(id: String)
}

/// The Home tab: this week at a glance, the workout to resume or start, and
/// the lifts from history. The one volt action sits in the thumb zone.
public struct HomeScreen: View {
    private let onRoute: (HomeRoute) -> Void
    private let now: Date
    private let offersHealth: Bool

    @Query private var athletes: [Athlete]
    @Query private var running: [Workout]
    @Query private var thisWeek: [Workout]
    @Query(ExerciseStatsQuery.recent(limit: 6)) private var lifts: [ExerciseStats]
    @Query(ProgramQuery.all()) private var programs: [Program]
    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    @Query private var healthDays: [BodyMetric]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    @Query(ReportQuery.unseen()) private var newReports: [SavedReport]
    /// "Not now" on the Connect your AI card puts it away on this phone.
    @AppStorage("home.connectAI.dismissed") private var dismissedConnectAI = false
    /// Worked out when the stored days change, never in `body`.
    @State private var readiness: ReadinessResult?

    /// - Parameter offersHealth: true while Apple Health has not been asked
    ///   for, so the readiness card offers to connect it.
    public init(now: Date = .now, offersHealth: Bool = false, onRoute: @escaping (HomeRoute) -> Void) {
        self.now = now
        self.offersHealth = offersHealth
        self.onRoute = onRoute
        _athletes = Query(FetchDescriptor<Athlete>(sortBy: [SortDescriptor(\.createdAt)]))
        _running = Query(WorkoutQuery.inProgress())
        _thisWeek = Query(WorkoutQuery.completed(in: WeekDays(containing: now).interval))
        _healthDays = Query(MetricQuery.readinessDays(endingOn: now))
    }

    public var body: some View {
        let week = WeekDays(containing: now, trainedOn: Set(thisWeek.map(\.localDate)))
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    header
                    WeekStrip(days: week.days)
                    if let readiness {
                        ReadinessCard(result: readiness)
                    } else if offersHealth {
                        HealthPromptCard { onRoute(.connectHealth) }
                    }
                    if connections.isEmpty, !dismissedConnectAI, running.isEmpty {
                        ConnectAICard {
                            onRoute(.connectAI)
                        } onDismiss: {
                            dismissedConnectAI = true
                        }
                    }
                    if let workout = running.first {
                        ResumeCard(workout: workout) { onRoute(.resumeWorkout) }
                    } else if let today {
                        TodayCard(day: today.day, program: today.program)
                    }
                    if let report = newReports.first {
                        ReportCard(report: report) { onRoute(.report(id: report.id)) }
                    }
                    ForEach(waiting) { proposal in
                        DraftCard(proposal: proposal) { onRoute(.review(proposalID: proposal.id)) }
                    }
                    if !lifts.isEmpty { history }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .safeAreaBar(edge: .bottom) { dock }
            .onChange(of: healthDays.map(\.updatedAt), initial: true) {
                readiness = MetricQuery.readiness(from: healthDays, on: now)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            SectionLabel(verbatim: now.formatted(.dateTime.weekday(.wide).day().month(.wide)), accent: true)
            Group {
                if let name = athletes.first?.displayName.split(separator: " ").first, lifts.isEmpty {
                    Text("Welcome, \(String(name))")
                } else {
                    Text("Today")
                }
            }
            .font(.topsetLargeTitle)
            .foregroundStyle(Palette.ink)
            .accessibilityAddTraits(.isHeader)
        }
        .padding(.top, Space.s4)
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("From your history")
            VStack(spacing: 0) {
                ForEach(lifts) { stats in
                    Button {
                        onRoute(.exercise(id: stats.exerciseID))
                    } label: {
                        LiftRow(stats: stats, now: now).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    if stats.exerciseID != lifts.last?.exerciseID {
                        Divider().padding(.leading, 48 + Space.s4 * 2)
                    }
                }
            }
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        }
    }

    /// The active program's day for today, unless it is already logged.
    private var today: (day: ProgramDay, program: Program)? {
        guard let program = programs.first(where: { $0.status == .active }), let plan = program.current?.plan,
            let calendar = program.calendar, calendar.week(of: now) >= 1, calendar.week(of: now) <= calendar.weeks,
            let day = plan.days.first(where: { $0.weekday == calendar.weekday(of: now) })
        else { return nil }
        let date = LocalDate.string(for: now)
        guard !thisWeek.contains(where: { $0.localDate == date && $0.name == day.name }) else { return nil }
        return (day, program)
    }

    private var waiting: [Proposal] {
        proposals.filter { $0.isPending(now: now) }
    }

    private var dock: some View {
        Group {
            if running.isEmpty, let today {
                PrimaryButton("Start \(today.day.name)", systemImage: "play.fill", detail: nil) {
                    onRoute(.startDay(today.day))
                }
            } else if running.isEmpty {
                PrimaryButton("Start an empty workout", systemImage: "plus") { onRoute(.startWorkout) }
            } else {
                PrimaryButton("Resume workout", systemImage: "play.fill") { onRoute(.resumeWorkout) }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }
}

#Preview {
    HomeScreen { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
