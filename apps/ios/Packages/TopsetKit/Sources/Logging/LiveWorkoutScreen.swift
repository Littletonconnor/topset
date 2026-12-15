import Activities
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training
import UIKit

/// The live workout, one lift at a time. A strip of every lift runs across
/// the top, a tick per set under each; the lift you're on fills the page
/// under it, warm-ups first, every set beside last time's. A superset is one
/// page, its sets in rounds, resting after the round. Logging a lift's last
/// set moves on to the next lift with sets left; swipe the page sideways for
/// the next or previous lift, or tap the strip for any other. Each lift's ⋯
/// menu holds history, swap, notes, sets, order, changes from now on, skip
/// and remove. Each set is a line but the one you're on, a card with big
/// fields and the check; tap a number to type on the keypad, which takes the
/// dock's place. Press and hold a set for its menu, or hold and drag it to
/// move it. Rest runs in a glass dock at the bottom.
struct LiveWorkoutScreen: View {
    let workout: Workout
    let athlete: Athlete?
    let onMinimize: () -> Void
    let onFinished: (WorkoutResult) -> Void
    let onDiscarded: () -> Void
    /// Ask your AI, a lift's plan from now on and your AI's change, drawn by `AppFeature`.
    var links: WorkoutLinks = .none

    @Environment(\.modelContext) var context
    /// The program day this workout is; nil without a program. See `loadPlan`.
    @State var plan: WorkoutPlan?
    /// The way back from the last change: "Saved as version 4", loads Topset moved.
    @State var toast: ToastMessage?
    /// A lighter day offered after a heavy first working set, shown in that lift's card until taken or passed.
    @State var lighterDay: LighterDay?
    @State var sheet: Sheet?
    @State var rpeSet: WorkoutSet?
    /// The rest bar swiped down to a pill; stays that way for the workout.
    @State var restTucked = false
    @State var confirmingDiscard = false
    @State var confirmingFinish = false
    @State var removing: WorkoutExercise?
    /// A superset whose lifts Remove both lifts is asking about.
    @State var removingSuperset: WorkoutExercise?
    /// A superset's lift was just logged and the next lift of the round
    /// follows with no rest: the dock says Go.
    @State var goNext = false
    @State var logTick = 0
    /// What the last log plays: a tap, a finished lift, or a new best.
    @State var logCue: Cue = .setLogged
    /// The lift whose new-best band shows under its record set, for four seconds.
    @State var newBestBand: String?
    /// The set each lift celebrated today, so a best plays its moment once a workout.
    @State var celebrated: [String: String] = [:]
    @State var restOverTick = 0
    /// Light taps at 3, 2 and 1 seconds of rest left.
    @State var restCountTick = 0
    /// When the last rest ran out, while the dock shows "Go" and the next set's Log button.
    @State var restOverAt: Date?
    /// The set the keypad types into, and what it holds; nil with the keypad away.
    @State var typing: SetTyping?
    /// Lifts Topset isn't sure of yet: their loads move as working sets are rated; see `loadCalibration`.
    @State var calibrating: [String: CalibrationState] = [:]
    /// Each lift's best est. 1RM before this workout, read with `calibrating`.
    @State var priorBests: [String: Double] = [:]
    /// The lifter's bar and plates, read with `calibrating`, so a floor pull
    /// under their plate height says to set the bar on blocks.
    @State var gym: GymInput = .standard
    /// The id of the lift on screen; nil shows the last lift.
    @State var open: String?
    /// False until the screen has shown the first lift with sets left.
    @State var didOpen = false
    /// True while the rest timer runs; the dock shows it.
    @State var resting = false
    /// The exercise whose set started the rest, for the rest timer sheet.
    @State var restExercise: String?
    /// The hold timer running on a plank's set, while it runs.
    @State var hold: HoldTimer?
    /// Light taps at 3, 2 and 1 of the hold's lead-in, then one at the planned time.
    @State var holdTick = 0
    @State var holdDoneTick = 0

    var body: some View {
        let progress = WorkoutProgress(workout)
        lifecycle(haptics(screen(progress)), progress: progress)
    }

    /// The list, dock, toast, toolbar and sheets. The body is split in three so
    /// the compiler type-checks each chain of modifiers on its own.
    private func screen(_ progress: WorkoutProgress) -> some View {
        VStack(spacing: Space.s2) {
            if !progress.entries.isEmpty { strip(progress) }
            ScrollView {
                page(progress)
                    .padding(.horizontal, Space.s4)
                    .padding(.top, Space.s2)
                    .padding(.bottom, Space.s8)
                    // A tap on the page, off any field or button, puts the keypad away.
                    .contentShape(.rect)
                    .onTapGesture { putKeypadAway() }
            }
            .scrollIndicators(.hidden)
            // Scrolling the page puts the keypad away, as Messages does with its keyboard.
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { putKeypadAway() }
            }
            // Swipe sideways for the next or the previous lift; up and down still scroll.
            .simultaneousGesture(
                DragGesture(minimumDistance: 30).onEnded { value in swipe(value.translation, progress) }
            )
            // Content passing under the strip stops at a crisp edge instead of showing through.
            .scrollEdgeEffectStyle(.hard, for: .top)
            // A new lift is a new page, starting at its top.
            .id(shownRow(ExerciseRow.rows(progress.blocks))?.id)
            .motionTransition(.fade)
        }
        .motion(.enter, value: shownRow(ExerciseRow.rows(progress.blocks))?.id)
        .overlay {
            if progress.entries.isEmpty { emptyState }
        }
        .background(Palette.bg)
        // Before the dock, so the toast sits above the rest timer and Log set, never on them.
        .toast($toast)
        .safeAreaBar(edge: .bottom) {
            if let typing {
                keypad(typing).motionTransition(.slide(.bottom))
            } else {
                dock(progress)
            }
        }
        .motion(typing == nil ? .exit : .enter, value: typing == nil)
        .toolbar { toolbar(progress) }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $sheet, content: sheetContent)
        .onChange(of: sheet?.reachesProgram ?? false) { was, now in if was && !now { loadPlan() } }
    }

    /// The haptics and sounds, from the `Cue` map: a tap per set, success
    /// when a lift is done, the full pattern for a new best, two taps and a
    /// chime when rest is over. Each dialog sits on the control that asks:
    /// Finish in the toolbar, and each exercise's card for Remove.
    private func haptics(_ content: some View) -> some View {
        content
            .cue(trigger: logTick) { _, _ in logCue }
            .cue(.restOver, trigger: restOverTick)
            .cue(.restTick, trigger: restCountTick)
            .cue(.restTick, trigger: holdTick)
            .cue(.success, trigger: holdDoneTick)
    }

    /// The rest timer, Live Activity, rest notification, plan and screen-awake work.
    private func lifecycle(_ content: some View, progress: WorkoutProgress) -> some View {
        content
            .task(id: workout.restEndsAt) { await waitForRestToEnd() }
            .task(id: hold) { await followHold() }
            .task(id: newBestBand) { await followNewBest() }
            .onChange(of: activityKey, initial: true) {
                WorkoutActivity.sync(workout, enabled: athlete?.preferences?.liveActivity ?? true)
                if !didOpen || (open != nil && progress.entry(open) == nil) {
                    open = progress.opening
                    didOpen = true
                }
            }
            .onChange(of: Set(workout.exercises.map(\.exerciseID)), initial: true) { loadCalibration() }
            .onChange(of: open) { putKeypadAway() }
            .onChange(of: workout.restEndsAt, initial: true) { _, ends in
                RestNotification.follow(
                    restEndsAt: ends, next: WorkoutActivity.state(of: workout).next, athlete: athlete)
            }
            .onAppear {
                loadPlan()
                UIApplication.shared.isIdleTimerDisabled = athlete?.preferences?.keepAwake ?? true
                if ScreenTour.current == "workout-keypad", let set = progress.current { type(set, .weight) }
            }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    /// Changes when anything the Live Activity shows does: a write, or the rest timer moving.
    private var activityKey: [Double] {
        [Double(workout.rev), workout.restEndsAt?.timeIntervalSinceReferenceDate ?? 0]
    }

    /// Opens the lift a sideways swipe points to, if there is one.
    private func swipe(_ translation: CGSize, _ progress: WorkoutProgress) {
        let rows = ExerciseRow.rows(progress.blocks)
        guard let step = ExerciseRow.swipeStep(translation),
            let row = ExerciseRow.neighbour(of: shownRow(rows)?.id, in: rows, step: step)
        else { return }
        open = row.id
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
