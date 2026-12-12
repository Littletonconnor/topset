import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training
import UIKit

/// The live workout, every exercise on one page. Only the lift you're on is
/// open, as a table of its sets beside last time's (Hevy's layout); finished
/// lifts fold to one line and the rest show their target. Logging a lift's
/// last set folds it and opens the next. Each lift's ⋯ menu holds history,
/// swap, notes, sets, order, skip and remove. Rest runs in a glass dock at
/// the bottom (RFC 0008, part 4).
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
    @State var confirmingFinish = false
    @State var removing: WorkoutExercise?
    @State var logTick = 0
    @State var restOverTick = 0
    /// The open exercise's id; nil folds every lift.
    @State var open: String?
    /// False until the screen has opened the first lift, so folding all stays folded.
    @State var didOpen = false
    /// True while the rest timer runs; the dock shows it.
    @State var resting = false
    /// The exercise whose set started the rest, for the Rest done notification.
    @State var restExercise: String?

    var body: some View {
        let progress = WorkoutProgress(workout)
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Space.s3) {
                    if !progress.entries.isEmpty {
                        WorkoutStats(startedAt: workout.startedAt, progress: progress)
                    }
                    ForEach(Array(progress.entries.enumerated()), id: \.element.exercise.id) { index, entry in
                        exercise(entry, index: index, count: progress.entries.count)
                            .id(entry.exercise.id)
                    }
                    if !progress.entries.isEmpty {
                        SecondaryButton("Add exercise", systemImage: "plus") { sheet = .picker }
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s8)
                .animation(.snappy, value: open)
            }
            .scrollIndicators(.hidden)
            .onChange(of: open) { _, id in
                guard let id else { return }
                withAnimation(.snappy) { proxy.scrollTo(id, anchor: .top) }
            }
        }
        .overlay {
            if progress.entries.isEmpty { emptyState }
        }
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) { dock(progress) }
        .toolbar { toolbar(progress) }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $sheet, content: sheetContent)
        .confirmationDialog("Discard this workout?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
            Button("Discard workout", role: .destructive, action: discard)
        } message: {
            Text("Nothing is logged yet, so there is nothing to keep.")
        }
        .confirmationDialog(
            Text("Finish \(workout.name)?"), isPresented: $confirmingFinish, titleVisibility: .visible
        ) {
            Button("Finish and save", action: finish)
            Button("Keep going", role: .cancel) {}
        } message: {
            Text(finishMessage)
        }
        .confirmationDialog(
            Text(removing.map { "Remove \($0.name)?" } ?? ""),
            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
            titleVisibility: .visible,
            presenting: removing
        ) { exercise in
            Button("Remove from today", role: .destructive) { remove(exercise) }
            if exercise.sets.contains(where: \.isLogged) {
                Button("Skip, keep the logged sets") { log.skip(exercise) }
            }
        } message: { exercise in
            Text(removeMessage(exercise))
        }
        .sensoryFeedback(.success, trigger: logTick)
        .sensoryFeedback(.impact(weight: .heavy), trigger: restOverTick)
        .task(id: workout.restEndsAt) { await waitForRestToEnd() }
        .onChange(of: activityKey, initial: true) {
            WorkoutActivity.sync(workout, enabled: athlete?.preferences?.liveActivity ?? true)
            if !didOpen || (open != nil && progress.entry(open) == nil) {
                open = progress.opening
                didOpen = true
            }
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

    @ViewBuilder
    private func exercise(_ entry: WorkoutProgress.Entry, index: Int, count: Int) -> some View {
        let item = entry.exercise
        let menu = ExerciseMenu(
            hasNote: item.note != nil,
            isFirst: index == 0,
            isLast: index == count - 1,
            canSkip: entry.loggedCount > 0 && !entry.isDone,
            actions: menuActions(item)
        )
        if item.id == open {
            ExerciseCard(
                exercise: item,
                showsLastTime: athlete?.preferences?.showLastTime ?? true,
                menu: menu,
                actions: .init(
                    check: { toggle($0, via: .row) },
                    edit: { sheet = .edit($0, $1) },
                    setOptions: { sheet = .setOptions($0) },
                    addSet: { log.addSet(to: item) },
                    fold: { open = nil }
                )
            )
            .transition(.opacity)
        } else {
            ExerciseFoldRow(entry: entry) { open = item.id }
                .contextMenu { menu }
                .transition(.opacity)
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Empty workout", systemImage: "dumbbell")
        } description: {
            Text("Add the first exercise. It shows last time and pre-fills the numbers, so logging a set is one tap.")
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
                Text(timerInterval: workout.startedAt...Date.distantFuture, countsDown: false)
                    .monospacedDigit()
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            .accessibilityElement(children: .combine)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("Finish", action: askToFinish)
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
