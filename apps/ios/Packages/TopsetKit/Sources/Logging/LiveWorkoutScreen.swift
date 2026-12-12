import DesignSystem
import Store
import SwiftData
import SwiftUI
import UIKit

/// The live workout. Every set is one tap: the check on its row, or Log set in
/// the dock. Each tap writes to the phone's database and the screen updates
/// from that write, with the haptic, the volt check and the rest timer
/// starting together (RFC 0008, part 4).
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
    /// The exercise whose set started the rest, for the Rest done notification.
    @State var restExercise: String?

    var body: some View {
        let progress = WorkoutProgress(workout)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Space.s8) {
                ForEach(progress.entries, id: \.exercise.id) { entry in
                    section(entry, progress: progress)
                }
                if !progress.entries.isEmpty {
                    SecondaryButton("Add exercise", systemImage: "plus") { sheet = .picker }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s6)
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
        .sensoryFeedback(.success, trigger: logTick)
        .sensoryFeedback(.impact(weight: .heavy), trigger: restOverTick)
        .task(id: workout.restEndsAt) { await waitForRestToEnd() }
        .onChange(of: activityKey, initial: true) {
            WorkoutActivity.sync(workout, enabled: athlete?.preferences?.liveActivity ?? true)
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

    private func section(_ entry: WorkoutProgress.Entry, progress: WorkoutProgress) -> some View {
        ExerciseSection(
            entry: entry,
            current: progress.current,
            showsLastTime: athlete?.preferences?.showLastTime ?? true,
            actions: .init(
                check: { toggle($0, via: .row) },
                edit: { sheet = .edit($0, $1) },
                setOptions: { sheet = .setOptions($0) },
                exerciseOptions: { sheet = .exerciseOptions(entry.exercise) }
            )
        )
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No exercises yet", systemImage: "dumbbell")
        } description: {
            Text("Add the first one. Each set is pre-filled, so logging it is one tap.")
        }
    }

    private func dock(_ progress: WorkoutProgress) -> some View {
        let action: ActionDock.Action =
            if let current = progress.current {
                .log(current, label: label(of: current))
            } else if progress.entries.isEmpty {
                .addExercise
            } else {
                .finish
            }
        return ActionDock(
            workout: workout,
            action: action,
            rpeSet: rpeSet.map { ($0, label(of: $0)) },
            onAction: { perform(action) },
            onRate: rate,
            onAdjustRest: { WorkoutLog(context: context).adjustRest(of: workout, by: $0) }
        )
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
