import DesignSystem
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
}

/// The Home tab: this week at a glance, the workout to resume or start, and
/// the lifts from history. The one volt action sits in the thumb zone.
public struct HomeScreen: View {
    private let onRoute: (HomeRoute) -> Void
    private let now: Date

    @Query private var athletes: [Athlete]
    @Query private var running: [Workout]
    @Query private var thisWeek: [Workout]
    @Query(ExerciseStatsQuery.recent(limit: 6)) private var lifts: [ExerciseStats]

    public init(now: Date = .now, onRoute: @escaping (HomeRoute) -> Void) {
        self.now = now
        self.onRoute = onRoute
        _athletes = Query(FetchDescriptor<Athlete>(sortBy: [SortDescriptor(\.createdAt)]))
        _running = Query(WorkoutQuery.inProgress())
        _thisWeek = Query(WorkoutQuery.completed(in: WeekDays(containing: now).interval))
    }

    public var body: some View {
        let week = WeekDays(containing: now, trainedOn: Set(thisWeek.map(\.localDate)))
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    header
                    WeekStrip(days: week.days)
                    if let workout = running.first {
                        ResumeCard(workout: workout) { onRoute(.resumeWorkout) }
                    }
                    if !lifts.isEmpty { history }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .safeAreaBar(edge: .bottom) { dock }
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
            .font(.topsetTitle1)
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
                    LiftRow(stats: stats, now: now)
                    if stats.exerciseID != lifts.last?.exerciseID {
                        Divider().padding(.leading, 48 + Space.s4 * 2)
                    }
                }
            }
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        }
    }

    private var dock: some View {
        Group {
            if running.isEmpty {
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
