import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training
import UIKit

/// The live workout, one exercise per page. Swipe between exercises; the
/// last page lists them all. Each page shows the set you're on big enough to
/// read from the bench, last time beside every set and the last three
/// sessions. The dock under the thumb logs the page's next set in one tap,
/// then holds the rest timer in the button's place (RFC 0008, part 4).
struct LiveWorkoutScreen: View {
    let workout: Workout
    let athlete: Athlete?
    let onMinimize: () -> Void
    let onFinished: (WorkoutResult) -> Void
    let onDiscarded: () -> Void

    @Environment(\.modelContext) var context
    @State var sheet: Sheet?
    @State var rpeSet: WorkoutSet?
    @State var confirmingDiscard = false
    @State var logTick = 0
    @State var restOverTick = 0
    /// The page on screen: an exercise's id, or `WorkoutProgress.overview`.
    @State var page = ""
    /// True while the rest timer runs; the dock shows it in the button's place.
    @State var resting = false
    /// The exercise whose set started the rest, for the Rest done notification.
    @State var restExercise: String?

    var body: some View {
        let progress = WorkoutProgress(workout)
        pager(progress)
            .overlay {
                if progress.entries.isEmpty { emptyState }
            }
            .background(Palette.bg)
            .safeAreaBar(edge: .top) {
                if !progress.entries.isEmpty { PagerDots(dots: dots(progress), page: $page.animation(.snappy)) }
            }
            .safeAreaBar(edge: .bottom) { dock(progress) }
            .toolbar { toolbar(progress) }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $sheet, content: sheetContent)
            .confirmationDialog("Discard this workout?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
                Button("Discard workout", role: .destructive, action: discard)
            } message: {
                Text("Nothing is logged yet, so there is nothing to keep.")
            }
            .sensoryFeedback(.success, trigger: logTick)
            .sensoryFeedback(.impact(weight: .heavy), trigger: restOverTick)
            .task(id: workout.restEndsAt) { await waitForRestToEnd() }
            .onChange(of: activityKey, initial: true) {
                WorkoutActivity.sync(workout, enabled: athlete?.preferences?.liveActivity ?? true)
                if page != WorkoutProgress.overview, progress.entry(page) == nil { page = progress.openingPage }
            }
            .onChange(of: workout.restEndsAt, initial: true) { _, ends in
                RestNotification.follow(restEndsAt: ends, exercise: restExercise, athlete: athlete)
            }
            .onAppear {
                UIApplication.shared.isIdleTimerDisabled = athlete?.preferences?.keepAwake ?? true
                if ScreenTour.current == "workout-keypad", let set = progress.current { sheet = .edit(set, .weight) }
            }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func pager(_ progress: WorkoutProgress) -> some View {
        TabView(selection: $page) {
            ForEach(progress.entries, id: \.exercise.id) { entry in
                ExercisePage(
                    exercise: entry.exercise,
                    gym: athlete?.defaultGym?.input ?? .standard,
                    showsLastTime: athlete?.preferences?.showLastTime ?? true,
                    actions: .init(
                        check: { toggle($0, via: .row) },
                        edit: { sheet = .edit($0, $1) },
                        setOptions: { sheet = .setOptions($0) },
                        exerciseOptions: { sheet = .exerciseOptions(entry.exercise) }
                    )
                )
                .tag(entry.exercise.id)
            }
            if !progress.entries.isEmpty {
                WorkoutOverviewPage(
                    entries: progress.entries,
                    onOpen: { id in withAnimation(.snappy) { page = id } },
                    onAdd: { sheet = .picker }
                )
                .tag(WorkoutProgress.overview)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }

    private func dots(_ progress: WorkoutProgress) -> [PagerDots.Dot] {
        progress.entries.map { PagerDots.Dot(id: $0.exercise.id, isDone: $0.isDone) }
            + [PagerDots.Dot(id: WorkoutProgress.overview, isDone: progress.current == nil)]
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No exercises yet", systemImage: "dumbbell")
        } description: {
            Text("Add the first one. Each set is pre-filled, so logging it is one tap.")
        }
    }

    @ToolbarContentBuilder
    private func toolbar(_ progress: WorkoutProgress) -> some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Minimize", systemImage: "chevron.down", action: onMinimize)
        }
        ToolbarItem(placement: .principal) {
            VStack(spacing: 0) {
                Text(workout.name).font(.topsetHeadline)
                HStack(spacing: Space.s1) {
                    Text(timerInterval: workout.startedAt...Date.distantFuture, countsDown: false)
                        .monospacedDigit()
                    Text(verbatim: "· \(progress.loggedCount) of \(progress.totalCount) sets")
                }
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            }
            .accessibilityElement(children: .combine)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("Finish", action: finish)
                .fontWeight(.bold)
                .foregroundStyle(Palette.accentText)
        }
    }

    /// Changes when anything the Live Activity shows does: a write, or the rest timer moving.
    private var activityKey: [Double] {
        [Double(workout.rev), workout.restEndsAt?.timeIntervalSinceReferenceDate ?? 0]
    }

    func label(of set: WorkoutSet) -> String {
        WorkoutProgress.label(of: set, in: set.exercise?.orderedSets ?? [set])
    }
}

#Preview {
    NavigationStack {
        LiveWorkoutScreen(
            workout: Workout(name: "Push A"),
            athlete: nil,
            onMinimize: {},
            onFinished: { _ in },
            onDiscarded: {}
        )
    }
    .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
