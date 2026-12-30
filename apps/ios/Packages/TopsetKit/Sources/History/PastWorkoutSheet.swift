import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// What you did in one workout: each lift with its sets as one line per
/// weight and what moved since it last ran. Another workout on the same day
/// has a sheet of its own. Tap a lift for its page; ⋯, or a long press on an
/// exercise, edits, notes, shares or deletes the workout. Do this again at the
/// foot starts it fresh, with today's targets. Reads the phone's database only.
struct PastWorkoutSheet: View {
    /// Which workout, and the day it was done, for the sheet's title before it is read.
    struct Opened: Identifiable, Hashable {
        /// The workout's id.
        let id: String
        /// "2026-12-22".
        let key: String
        let date: Date
    }

    private let opened: Opened
    /// Starts a workout like this one; the sheet closes first.
    let onAgain: (Workout) -> Void
    /// The share card and Edit sets for the workout, drawn by `AppFeature`.
    let links: PastWorkoutLinks

    @Environment(\.modelContext) var context
    @Environment(\.dismiss) private var dismiss
    /// The one workout, or none once it is deleted.
    @Query private var workouts: [Workout]
    @State private var path: [ExerciseScreen.Route] = []
    @State private var detent: PresentationDetent = Self.firstDetent
    @State var isDeleting = false
    /// The lift row whose long press asked to delete, or nil for the ⋯ menu.
    @State var deletingFrom: String?
    @State var isNoting = false
    @State var note = ""
    /// The workout whose sets are being edited.
    @State var editing: Workout?
    /// The workout whose share card is open.
    @State var sharing: ShareMoment?
    /// Made when the workout changes, so drawing only reads.
    @State private var summary = DaySummary([])
    /// "6:12 PM · 9 sets".
    @State private var detail = ""
    /// Exercises with a new best on the day.
    @State var bests: Set<String> = []
    /// What moved in each lift since its session before this day.
    @State var changes: [String: SessionChange] = [:]
    /// A workout is running, so the button resumes it instead.
    @State private var running = false

    /// "Today", "Yesterday", else "Friday, Dec 11". Fixed for the sheet.
    private let title: String

    /// Opens a little over half the screen, so the ⋯ sits in the top half and
    /// iOS drops its menu down inside the sheet. At `.medium` the ⋯ falls
    /// just below the middle, and the menu opens upward over the calendar.
    static var firstDetent: PresentationDetent { .fraction(0.62) }

    init(
        _ opened: Opened, links: PastWorkoutLinks, onAgain: @escaping (Workout) -> Void
    ) {
        self.links = links
        self.opened = opened
        self.onAgain = onAgain
        let calendar = Calendar.current
        let date = opened.date
        title =
            calendar.isDateInToday(date)
            ? String(localized: "Today")
            : calendar.isDateInYesterday(date)
                ? String(localized: "Yesterday") : date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
        _workouts = Query(WorkoutQuery.completed(id: opened.id))
    }

    var body: some View {
        dialogs(on: content)
    }

    private var content: some View {
        NavigationStack(path: $path) {
            SkyPage(title: summary.title, light: light) { place in
                SkyHeader(picture, place: place, light: light, startsBesideBar: true) {
                    SkyWords(eyebrow: title, title: summary.title, detail: detail)
                        // Clear of ⋯ and ✕ beside it: a long name wraps before them.
                        .padding(.trailing, 2 * HitTarget.min + Space.s2)
                } ground: {
                }
            } rest: {
                lifts
                notes
            }
            .safeAreaBar(edge: .bottom) { againButton }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { menu }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .navigationDestination(for: ExerciseScreen.Route.self) { route in
                ExerciseScreen(exerciseID: route.exerciseID, day: route.day)
            }
        }
        .sheet(item: $sharing) { moment in links.share(moment) }
        .sheet(item: $editing) { workout in links.edit(workout) }
        .presentationDetents([Self.firstDetent, .large], selection: $detent)
        .presentationDragIndicator(.visible)
        .onChange(of: path.isEmpty) { _, isEmpty in
            if !isEmpty { detent = .large }
        }
        .onChange(of: workouts.isEmpty) { _, isEmpty in
            if isEmpty { dismiss() }
        }
        .onChange(of: workouts.map { "\($0.id):\($0.rev)" }, initial: true) {
            readWorkout()
        }
        // The sets too, so an edited weight compares again.
        .task(id: summary.lifts.map { Logged(id: $0.id, sets: $0.lines.flatMap(\.sets)) }) { await loadChanges() }
    }

    var workout: Workout? { workouts.first }

    /// The workout in words, worked out when it changes so drawing only reads.
    private func readWorkout() {
        summary = DaySummary(workouts.map(DaySummary.Entry.init))
        detail = [started?.formatted(date: .omitted, time: .shortened), summary.sets].compactMap(\.self)
            .joined(separator: " · ")
    }

    /// Do this again: the workout, started fresh. While another
    /// workout runs it reads Resume workout and opens that one.
    @ViewBuilder
    private var againButton: some View {
        if let workout {
            PrimaryButton(running ? "Resume workout" : "Do this again") { again(workout) }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
                .onAppear { running = WorkoutLog(context: context).activeWorkout() != nil }
        }
    }

    func again(_ workout: Workout) {
        onAgain(workout)
        dismiss()
    }

    private var lifts: some View {
        VStack(alignment: .trailing, spacing: Space.s1) {
            // It keeps its height while the changes load, so the lifts stay put.
            Text("Since last time")
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                .padding(.trailing, Space.s4)
                .opacity(isCompared ? 1 : 0)
                .accessibilityHidden(!isCompared)
            liftRows
        }
    }

    /// A lift was done before this day, so what moved has something to move from.
    private var isCompared: Bool { changes.values.contains { $0 != .first } }

    private var liftRows: some View {
        VStack(spacing: 0) {
            ForEach(summary.lifts) { lift in
                if lift.id != summary.lifts.first?.id { Divider().overlay(Palette.separator).padding(.leading, 72) }
                NavigationLink(value: ExerciseScreen.Route(lift.id, day: opened.key)) {
                    LiftRow(lift: lift, isBest: bests.contains(lift.id), change: changes[lift.id])
                }
                .buttonStyle(.plain)
                // The row lifts as its own card, so the menu reads as the pressed row's.
                .cardSurface()
                .contentShape(.contextMenuPreview, .rect(cornerRadius: Radius.xl))
                .contextMenu { workoutActions(from: lift.id) }
                .modifier(deleteDialog(from: lift.id))
            }
        }
        .cardSurface()
    }

    /// A lift and its sets that day, to tell when what moved has to be worked out again.
    private struct Logged: Equatable {
        let id: String
        let sets: [SetInput]
    }

    /// Each lift against its last session before the day, so a second workout of it that day never
    /// compares with the first.
    private func loadChanges() async {
        var found: [String: SessionChange] = [:]
        let start = Calendar.current.startOfDay(for: opened.date)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? opened.date
        bests = await TrainedMonthReader(modelContainer: context.container)
            .bests(on: DateInterval(start: start, end: end))
        for lift in summary.lifts {
            let history = await ExerciseHistoryQuery.load(lift.id, from: context.container)
            guard !Task.isCancelled else { return }
            let before = history.sessions.first { $0.date < start }
            let today = lift.lines.flatMap(\.sets)
            let tracking = Catalog.exercise(lift.id)?.tracking ?? .weightReps
            found[lift.id] = SessionChange.between(
                today, before?.sets, measure: SessionChange.measure(history, tracking: tracking),
                assisted: history.isAssisted)
        }
        changes = found
    }
}

extension PastWorkoutSheet {
    /// The light the workout was done in.
    fileprivate var light: TrailLight { TrailLight(at: started ?? opened.date) }

    private var started: Date? { workout?.startedAt }

    /// Its lifts side by side, a plate a set, gold on a new best.
    fileprivate var picture: HeaderPicture {
        .lifts(
            summary.lifts.map { lift in
                let sets = lift.lines.flatMap(\.sets).count { $0.type.isWork }
                return WorkoutFloor.Lift(
                    lift.id, sets: sets, isBest: (changes[lift.id] ?? .same).marksRecord(bests.contains(lift.id)))
            })
    }

    @ViewBuilder
    fileprivate var notes: some View {
        if let written = workout?.note {
            VStack(alignment: .leading, spacing: Space.s2) {
                SectionLabel("Note")
                Card {
                    Text(verbatim: written)
                        .font(.topsetBody)
                        .foregroundStyle(Palette.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}
