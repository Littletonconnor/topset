import Activities
import Contracts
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
/// set moves on to the next lift with sets left; the lifts are pages side by
/// side that follow the finger, so swipe for the next or previous lift, or
/// tap the strip for any other. Each lift's ⋯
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
    @Environment(\.scenePhase) private var scenePhase
    /// The guide is running this workout: it stays inside the app and is never saved.
    @Environment(\.practice) var practice
    /// The program day this workout is; nil without a program. See `loadPlan`.
    @State var plan: WorkoutPlan?
    /// The weeks ahead of each lift done at a percent of a max, by slot, read with `plan` for Why this weight.
    @State var percentWeeks: [String: [ProgramSpec.PercentWeek]] = [:]
    /// An AI is connected, so the toolbar offers Ask your AI. Read with `plan`, never while logging.
    @State var hasAI = false
    /// The way back from the last change: "Saved as version 4", loads Topset moved.
    @State var toast: ToastMessage?
    /// The max day this workout is, whose sets are attempts; nil on any other. See `readAttempts`.
    @State var maxDay: MaxDayRun?
    /// What the last cut to the time left took, so All of it puts it back.
    @State var cut: WorkoutCut?
    /// The times the clock offers, worked out when the workout changes, never in `body`.
    @State var minutesLeft: [Int] = []
    /// A lighter day offered after a heavy first working set, shown in that lift's card until taken or passed.
    @State var lighterDay: LighterDay?
    /// Heavier sets offered after one well past its reps, by lift; see `offerHeavier`.
    @State var heavier: [WorkoutExercise.ID: HeavierSets] = [:]
    @State var sheet: Sheet?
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
    /// Go has had its three seconds; see `followGo`.
    @State var goSeen = false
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
    /// Lifts Topset isn't sure of yet, with where each first guess came
    /// from: their loads move as working sets are rated; see `loadCalibration`.
    @State var calibrations: [String: Calibration] = [:]
    /// The history `calibrations` was read from as the workout opened, kept only until the rating offset is learned.
    @State var openingReads: FirstLoadReads? = FirstLoadReads()
    /// Each lift's last progression decision, read with `calibrating`, for Why this weight.
    @State var decided: [String: ExerciseStatsQuery.Decided] = [:]
    /// Lifts back after more than 4 weeks away, read with `calibrating`.
    @State var backFromBreak: Set<String> = []
    /// Each lift's best est. 1RM before this workout, read with `calibrating`.
    @State var priorBests: [String: Double] = [:]
    /// The lifter's bar and plates, read with `calibrating`, so a floor pull
    /// under their plate height says to set the bar on blocks.
    @State var gym: GymInput = .standard
    /// How far along each lift Topset isn't sure of is.
    var calibrating: [String: CalibrationState] { calibrations.mapValues(\.state) }
    /// The first lift here back after weeks away, read with `calibrating`:
    /// it alone opens with "First day back".
    @State var firstBackFromBreak: WorkoutExercise.ID?
    /// Lifts swapped away from on this weekday lately, read with `calibrating`; see `TakenLifts`.
    @State var oftenTaken: Set<String> = []
    /// The id of the lift on screen; nil shows the last lift.
    @State var open: String?
    /// The superset's lift tapped to do out of turn; see `SupersetCard`.
    @State var chosenLift: WorkoutExercise.ID?
    /// The row the pager rests on, following `open`; see `pager`.
    @State var pageID: WorkoutExercise.ID?
    /// The page the pager really shows; see `holdPage`.
    @State var pagerPlace = PagerPlace()
    /// False until the screen has shown the first lift with sets left.
    @State var didOpen = false
    /// The finished lift about to give way to the next; see `leave(after:)`.
    @State var leaving: Leaving?
    /// True while the rest timer runs; the dock shows it.
    @State var resting = false
    /// The exercise whose set started the rest, for the rest timer sheet.
    @State var restExercise: String?
    /// The hold timer running on a plank's set, while it runs.
    @State var hold: HoldTimer?
    /// Light taps at 3, 2 and 1 of the hold's lead-in, then one at the planned time.
    @State var holdTick = 0
    @State var holdDoneTick = 0

    /// Reps left in a lifter's first year, RPE after.
    var effort: EffortScale { EffortScale(athlete) }

    var body: some View {
        let progress = WorkoutProgress(workout)
        lifecycle(haptics(screen(progress)), progress: progress)
            .onChange(of: place(in: progress)) { _, place in if practice == nil { place.keep() } }
    }

    /// The list, dock, toast, toolbar and sheets. The body is split in three so
    /// the compiler type-checks each chain of modifiers on its own.
    private func screen(_ progress: WorkoutProgress) -> some View {
        VStack(spacing: Space.s2) {
            if !progress.entries.isEmpty { strip(progress) }
            UnsavedNotice().padding(.horizontal, Space.s4)
            pager(progress)
        }
        .overlay {
            if progress.entries.isEmpty { emptyState }
        }
        .background(Palette.bg)
        // Before the dock, so the toast sits above the rest timer and Log set, never on them.
        .toast($toast)
        .safeAreaBar(edge: .bottom) {
            if let typing = shownTyping {
                keypad(typing).motionTransition(.slide(.bottom))
            } else {
                dock(progress)
            }
        }
        .motion(typing == nil ? .exit : .enter, value: typing == nil)
        .toolbar { toolbar(progress) }
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityAction(.magicTap) { logByMagicTap() }
        .practiceSpot(.keypad, when: typing != nil)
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

    /// The rest timer, Live Activity and its rest alert, plan and screen-awake work.
    private func lifecycle(_ content: some View, progress: WorkoutProgress) -> some View {
        content
            .task(id: workout.restEndsAt) { await waitForRestToEnd() }
            .task(id: goKey) { await followGo() }
            .task(id: hold) { await followHold() }
            .task(id: newBestBand) { await followNewBest() }
            .task(id: leaving) { await followLeaving() }
            // Again on coming on screen: a launch in the background could not start it.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { syncActivity() }
                // Before the background: the app switcher can end the app from here.
                if phase != .active { keepTyped() }
            }
            .onChange(of: activityKey, initial: true) {
                syncActivity()
                if shownTyping == nil { typing = nil }
                if !didOpen {
                    openWhereLeft(progress)
                } else if open != nil, progress.entry(open) == nil {
                    open = progress.opening
                }
            }
            .onChange(of: Set(workout.exercises.map(\.exerciseID)), initial: true) { loadCalibration() }
            .onChange(of: workout.rev, initial: true) { minutesLeft = WorkoutLog.minutesLeft(in: workout) }
            .task(id: workout.id) {
                await log.learnRatingOffset(for: workout)
                readThroughOffset()
                // After the first lift opens, which puts a keypad away.
                if ScreenTour.current == "workout-keypad", let set = progress.current { type(set, .weight) }
            }
            .onChange(of: open) {
                leaving = nil
                putKeypadAwayFromOtherLifts()
            }
            .onChange(of: workout.restEndsAt, initial: true) {
                if practice == nil { RestAlert.follow(workout, athlete: athlete) }
            }
            .onAppear {
                loadPlan()
                readAttempts()
                UIApplication.shared.isIdleTimerDisabled = athlete?.preferences?.keepAwake ?? true
            }
            .onDisappear {
                keepTyped()
                UIApplication.shared.isIdleTimerDisabled = false
            }
    }

    /// Changes when anything the Live Activity shows does: a write, or the rest timer moving.
    private var activityKey: [Double] {
        [Double(workout.rev), workout.restEndsAt?.timeIntervalSinceReferenceDate ?? 0]
    }

    /// The Lock Screen follows this workout, unless it is the guide's.
    private func syncActivity() {
        guard practice == nil else { return }
        WorkoutActivity.sync(workout, enabled: athlete?.preferences?.liveActivity ?? true)
    }

    var hasLogged: Bool { workout.exercises.contains { $0.sets.contains { $0.isLogged } } }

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
