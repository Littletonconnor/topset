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

/// The Home tab. It answers three things in order: what to do today, how
/// last night went, and whether the training is adding up. Each part has one
/// job and changes with the state, so Home is useful with no program, no
/// Health and no history. The one volt action sits in the thumb zone.
public struct HomeScreen: View {
    let onRoute: (HomeRoute) -> Void
    let now: Date
    let offersHealth: Bool

    @Query private var running: [Workout]
    @Query var thisWeek: [Workout]
    @Query(ExerciseStatsQuery.recent(limit: 3)) var lifts: [ExerciseStats]
    @Query(ProgramQuery.all()) private var programs: [Program]
    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    @Query private var healthDays: [BodyMetric]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) var connections: [AIConnection]
    @Query(ReportQuery.unseen()) private var newReports: [SavedReport]
    /// ✕ on the Apple Health row puts it away on this phone.
    @AppStorage("home.health.dismissed") private var dismissedHealth = false
    /// Worked out when the stored days change, never in `body`.
    @State private var lastNight: LastNight?

    /// - Parameter offersHealth: true while Apple Health has not been asked
    ///   for, so Home offers it once.
    public init(now: Date = .now, offersHealth: Bool = false, onRoute: @escaping (HomeRoute) -> Void) {
        self.now = now
        self.offersHealth = offersHealth
        self.onRoute = onRoute
        _running = Query(WorkoutQuery.inProgress())
        _thisWeek = Query(WorkoutQuery.completed(in: WeekDays(containing: now).interval))
        _healthDays = Query(MetricQuery.readinessDays(endingOn: now))
    }

    public var body: some View {
        let program = programs.first { $0.status == .active }
        let plan = program?.current?.plan
        let today = HomeToday.resolve(
            program: plan, calendar: program?.calendar, doneToday: doneToday.map(\.name), now: now)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    header
                    banners
                    if plan != nil || !thisWeek.isEmpty {
                        WeekStrip(
                            days: WeekDays(containing: now, trainedOn: Set(thisWeek.map(\.localDate))).days,
                            planned: plan.map { Set($0.days.compactMap { $0.weekday?.number }) })
                    }
                    todaySection(today)
                    if let report = newReports.first {
                        ReportCard(report: report) { onRoute(.report(id: report.id)) }
                    }
                    if let lastNight { LastNightSection(lastNight: lastNight) }
                    if plan != nil || !thisWeek.isEmpty {
                        ThisWeekSection(tally: WeekTally(thisWeek, program: plan), range: weekRange)
                    }
                    if lastNight == nil, offersHealth, !dismissedHealth {
                        HealthOfferRow {
                            onRoute(.connectHealth)
                        } onDismiss: {
                            dismissedHealth = true
                        }
                    }
                    liftsSection
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .safeAreaBar(edge: .bottom) { dock(today) }
            .onChange(of: healthDays.map(\.updatedAt), initial: true) {
                let days = healthDays.compactMap { day in
                    day.kind.map { (kind: $0, value: day.value, localDate: day.localDate) }
                }
                lastNight = LastNight(days, today: LocalDate.string(for: now))
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(now, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(.topsetCallout).foregroundStyle(Palette.ink2)
            Text("Today").font(.topsetLargeTitle).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
        }
        .padding(.top, Space.s4)
    }

    /// A workout left open, then drafts from an AI: the things waiting on you.
    @ViewBuilder
    private var banners: some View {
        if let workout = running.first {
            ResumeCard(workout: workout) { onRoute(.resumeWorkout) }
        }
        ForEach(waiting) { proposal in
            DraftCard(proposal: proposal) { onRoute(.review(proposalID: proposal.id)) }
        }
    }

    private var waiting: [Proposal] {
        proposals.filter { $0.isPending(now: now) }
    }

    /// Workouts finished today, newest first.
    var doneToday: [Workout] {
        let date = LocalDate.string(for: now)
        return thisWeek.filter { $0.localDate == date }.reversed()
    }

    /// "14 – 20 Dec".
    private var weekRange: String {
        let interval = WeekDays(containing: now).interval
        let end = interval.end.addingTimeInterval(-1)
        return "\(interval.start.formatted(.dateTime.day())) – \(end.formatted(.dateTime.day().month(.abbreviated)))"
    }

    /// Start today's day; on any other day an empty workout, in grey, for
    /// days you train anyway. No button while a workout is open or once today is done.
    @ViewBuilder
    private func dock(_ today: HomeToday) -> some View {
        Group {
            if running.isEmpty, case .today(let day, _) = today {
                PrimaryButton("Start \(day.name)", systemImage: "play.fill", detail: nil) { onRoute(.startDay(day)) }
            } else if running.isEmpty, !isDone(today) {
                SecondaryButton("Start an empty workout", systemImage: "plus") { onRoute(.startWorkout) }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    private func isDone(_ today: HomeToday) -> Bool {
        if case .done = today { return true }
        return false
    }
}

#Preview {
    HomeScreen { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
