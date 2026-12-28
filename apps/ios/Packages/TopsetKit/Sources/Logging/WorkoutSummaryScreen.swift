import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// What the workout showed, right after Finish, light enough to read in a
/// glance: the date with the workout count, time, sets and lifts under the
/// title, the lifter's own bar taking this workout's plate, the one big moment
/// (new bests, a milestone or the biggest gain on last time), the week this workout fed as Home draws it with the workout
/// that comes next, the challenges it moved, what went well today in green,
/// every lift's next weight, and what to work on in orange. Every lift's sets, why
/// and what adds weight sit one tap away in its sheet.
struct WorkoutSummaryScreen: View {
    let result: WorkoutResult
    let workout: Workout
    var links: WorkoutLinks = .none
    private let athlete: Athlete?
    /// The lifts of a max day, whose attempts are rated as they are made.
    private let attempts: Set<String>
    /// A set of this lift was rated, or its rating taken back: the result needs working out again.
    private let onRated: (String) -> Void
    /// Opens how the week went, from its last workout.
    let onWeek: () -> Void
    let onDone: () -> Void
    /// The moment, the lists and the lifts, worked out once from the result.
    private let summary: WorkoutSummaryText.Summary
    private let week: FinishWeek?

    /// One of the first three workouts, when the summary shows every lift's next weight.
    private var isNewHere: Bool { (week?.lifetime ?? .max) <= 3 }

    init(
        result: WorkoutResult, workout: Workout, week: FinishWeek? = nil, effort: EffortScale = .rpe,
        links: WorkoutLinks = .none, athlete: Athlete? = nil, onRated: @escaping (String) -> Void = { _ in },
        onWeek: @escaping () -> Void = {}, onDone: @escaping () -> Void
    ) {
        self.result = result
        self.workout = workout
        self.links = links
        self.athlete = athlete
        self.onRated = onRated
        attempts = Set(MaxDayRun.holds(workout.id)?.lifts.map(\.exerciseID) ?? [])
        self.onWeek = onWeek
        self.onDone = onDone
        self.week = week
        summary = WorkoutSummaryText.Summary(result, week: week, effort: effort)
    }

    @Environment(\.modelContext) private var context
    @Environment(\.practice) private var practice
    @State private var writingNote = false
    /// The early deload this workout found, until the lifter answers it.
    @State private var deload: EarlyDeload?
    @State private var sharing = false
    /// Edit sets, opened to fix a weight that looks mistyped.
    @State private var editing = false
    /// The sets to rate and the gym's plates, while their sheet is open.
    @State private var rating: Rating?
    /// The lift whose sheet is open.
    @State private var opened: WorkoutResult.NextTime?

    /// Where the guide holds Next time: a third down, so its first lift shows at any text size.
    private static let practiceAnchor = UnitPoint(x: 0.5, y: 0.3)

    var body: some View {
        ScrollViewReader { proxy in
            page
                // The guide is about Next time, which can sit under the fold.
                .onChange(of: week, initial: true) {
                    if practice != nil { proxy.scrollTo(NextTimeSection.practiceID, anchor: Self.practiceAnchor) }
                }
        }
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header
                UnsavedNotice()
                if let bar = ownBar {
                    OwnBarAfterWorkout(week: bar, next: summary.week?.next)
                }
                if let back = summary.back { SummaryBack(back: back) }
                if let moment = summary.moment { SummaryMoment(moment: moment) }
                // The bar above already counts the week, so the seven discs would say it twice.
                if ownBar == nil, let week = summary.week { SummaryWeek(week: week) }
                if !doubted.isEmpty { WeightsToCheck(sets: doubted, fix: { editing = true }, confirm: confirm) }
                if let deload {
                    DeloadOfferCard(
                        headline: deload.headline, detail: deload.detail,
                        take: deload.week == nil ? nil : { answer(deload, take: true) },
                        dismiss: { answer(deload, take: false) })
                }
                links.content(.countsFor(localDate: workout.localDate)) { _ in }
                if !summary.wentWell.isEmpty {
                    SummaryLinesSection(title: "Went well", lines: summary.wentWell, result: result) { opened = $0 }
                }
                if !summary.next.isEmpty {
                    if practice != nil {
                        Color.clear.frame(height: 0).id(NextTimeSection.practiceID).padding(.bottom, -Space.s6)
                    }
                    NextTimeSection(
                        next: summary.next, isNewHere: isNewHere, missing: missing,
                        whyRate: MissingRatings.why(for: athlete), rate: openRating,
                        open: { opened = $0 }
                    )
                    // Starts over once the week is read, and when a rating leaves no weight moving.
                    .id([isNewHere, summary.next.moving.isEmpty])
                }
                if !summary.workOn.isEmpty {
                    SummaryLinesSection(title: "Work on", lines: summary.workOn, result: result) { opened = $0 }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Workout complete")
        .navigationBarTitleDisplayMode(.inline)
        .scrollEdgeEffectStyle(.hard, for: .top)
        .navigationBarBackButtonHidden()
        .safeAreaBar(edge: .bottom) {
            // The guide's card has the way on, so Done would only repeat it.
            if practice == nil { dock }
        }
        .aboveGuideCard()
        .sheet(isPresented: $writingNote) {
            NoteSheet(initial: workout.note ?? "", exerciseID: workout.orderedExercises.first?.exerciseID) { text, _ in
                WorkoutLog(context: context).saveNote(text, on: workout)
            }
        }
        .sheet(isPresented: $editing) { EditSetsScreen(workout: workout) }
        .sheet(isPresented: $sharing) { links.content(.share(shareMoments)) { _ in } }
        .sheet(item: $rating) { rating in
            AddRatingSheet(sets: rating.sets, gym: rating.gym, onRate: rate)
        }
        .sheet(item: $opened) { next in LiftResultSheet(next: next, best: result.best(for: next.exerciseID)) }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(workout.note == nil ? "Add a note" : "Edit note", systemImage: "square.and.pencil") {
                    writingNote = true
                }
                .disabled(practice != nil)
            }
        }
        .cueOnAppear(.workoutDone)
        .onAppear { deload = result.earlyDeload }
    }

    /// The week for the lifter's own bar, once this workout has a plate on it.
    private var ownBar: FinishWeek? { week.flatMap { $0.plates.last?.isToday == true ? $0 : nil } }

    /// Sets logged with a weight that looks mistyped, still to be fixed or confirmed.
    private var doubted: [WorkoutSet] {
        workout.orderedExercises.flatMap(\.orderedSets).filter { $0.isLogged && $0.loadInDoubt }
    }

    /// The Stack bars fill from the bottom as the workout-done swell plays.
    private var header: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: result.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                Text(workout.startedAt, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink2)
                Text(verbatim: summary.meta)
                    .font(.topsetBody)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
            StackBars(size: 40, order: .fromBottom)
        }
        .padding(.top, Space.s4)
    }

    private var dock: some View {
        HStack(spacing: Space.s2) {
            SecondaryButton("Share", systemImage: "square.and.arrow.up") { sharing = true }
            if week?.isReady == true {
                PrimaryButton("See your week", action: onWeek)
            } else {
                PrimaryButton("Done", action: onDone)
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }
}

extension WorkoutSummaryScreen {
    /// Logged sets still to rate. The guide rates its own as it goes.
    private var missing: [WorkoutSet] {
        practice == nil ? MissingRatings.sets(in: workout, athlete: athlete, attempts: attempts) : []
    }

    private func openRating() {
        rating = Rating(sets: missing, gym: WorkoutLog(context: context).gym)
    }

    private func rate(_ set: WorkoutSet, _ value: Double?) {
        guard !set.isGone, let lift = set.exercise?.exerciseID else { return }
        WorkoutLog(context: context).rate(set, rpe: value)
        onRated(lift)
    }

    /// The weight is right: the lift's bests and next weight take it in.
    private func confirm(_ set: WorkoutSet) {
        guard let lift = set.exercise?.exerciseID else { return }
        let log = WorkoutLog(context: context)
        Motion.animate(.layout) { log.confirmLoad(of: set) }
        Task { await log.refigure([lift]) }
    }

    /// Makes next week lighter, or puts the offer away; the card leaves either way.
    private func answer(_ offer: EarlyDeload, take: Bool) {
        if take {
            ProgramBook(context: context).takeDeload(offer)
        } else {
            WorkoutLog(context: context).answer(offer)
        }
        Motion.animate(.layout) { deload = nil }
    }

    /// What the rating sheet opens with, kept as its sets lose their place in the list.
    private struct Rating: Identifiable {
        let id = UUID()
        let sets: [WorkoutSet]
        let gym: GymInput
    }

    private var shareMoments: [ShareMoment] {
        let bests = Set(result.bests.map(\.exerciseID))
        return WorkoutSummaryText.shareMoments(result, workout: WorkoutShare.moment(of: workout, bests: bests))
    }
}
