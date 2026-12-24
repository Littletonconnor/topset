import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// What you lifted on one day: each lift once with its sets as one line per
/// weight and what moved since it last ran, and the workout names on one
/// quiet line. Tap a lift for its page; ⋯,
/// or a long press on an exercise, edits, repeats, notes, shares or deletes a workout. Do
/// this again at the foot starts the day's workout fresh, with today's targets. Reads the phone's database only.
struct DaySheet: View {
    let key: String
    let date: Date
    /// Starts a workout like this one; the sheet closes first.
    let onAgain: (Workout) -> Void
    /// The share card and Edit sets for one of the day's workouts, drawn by `AppFeature`.
    let links: PastWorkoutLinks

    @Environment(\.modelContext) var context
    @Environment(\.dismiss) private var dismiss
    @Query var workouts: [Workout]
    @Query private var stats: [ExerciseStats]
    @State private var path: [ExerciseScreen.Route] = []
    @State private var detent: PresentationDetent = Self.firstDetent
    @State var deleting: Workout?
    /// The lift row whose long press asked to delete, or nil for the ⋯ menu.
    @State var deletingFrom: String?
    /// The workout whose note is being typed.
    @State var noting: Workout?
    @State var note = ""
    /// The workout whose sets are being edited.
    @State var editing: Workout?
    /// The workout whose share card is open.
    @State var sharing: ShareMoment?
    /// Made when the day's workouts change, so drawing only reads.
    @State private var summary = DaySummary([])
    /// Exercises whose best estimated max ever was set on this day.
    @State var bests: Set<String> = []
    /// What moved in each lift since its session before this day.
    @State var changes: [String: SessionChange] = [:]
    /// "Squat · 8:02 AM · 4 sets", each workout's menu group title, by id.
    @State var labels: [String: String] = [:]

    /// A workout is running, so the button resumes it instead.
    @State private var running = false

    /// "Today", "Yesterday", else "Friday, December 11". Fixed for the sheet.
    private let title: String

    /// Opens a little over half the screen, so the ⋯ sits in the top half and
    /// iOS drops its menu down inside the sheet. At `.medium` the ⋯ falls
    /// just below the middle, and the menu opens upward over the calendar.
    static var firstDetent: PresentationDetent { .fraction(0.62) }

    init(
        key: String, date: Date, links: PastWorkoutLinks, onAgain: @escaping (Workout) -> Void
    ) {
        self.links = links
        self.key = key
        self.date = date
        self.onAgain = onAgain
        let calendar = Calendar.current
        title =
            calendar.isDateInToday(date)
            ? String(localized: "Today")
            : calendar.isDateInYesterday(date)
                ? String(localized: "Yesterday") : date.formatted(.dateTime.weekday(.wide).month(.wide).day())
        _workouts = Query(WorkoutQuery.completed(onDay: key))
    }

    var body: some View {
        dialogs(on: content)
    }

    private var content: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    scene
                    lifts
                    notes
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .safeAreaBar(edge: .bottom) { againButton }
            .navigationTitle(title)
            .navigationSubtitle(summary.subtitle)
            .navigationBarTitleDisplayMode(.inline)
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
            summary = DaySummary(workouts.map(DaySummary.Entry.init))
            labels = Dictionary(
                uniqueKeysWithValues: workouts.map { ($0.id, "\($0.name) · \(time($0)) · \(setsText($0))") })
        }
        // The sets too, so an edited weight compares again.
        .task(id: summary.lifts.map { Logged(id: $0.id, sets: $0.lines.flatMap(\.sets)) }) { await loadChanges() }
        .onChange(of: stats.map(\.bestAt), initial: true) {
            let onDay = stats.filter { $0.bestAt.map { LocalDate.string(for: $0) == key } ?? false }
            bests = Set(onDay.map(\.exerciseID))
        }
    }

    /// Do this again: the day's last workout, started fresh. While another
    /// workout runs it reads Resume workout and opens that one.
    @ViewBuilder
    private var againButton: some View {
        if let last = workouts.max(by: { $0.startedAt < $1.startedAt }) {
            PrimaryButton(running ? "Resume workout" : "Do this again") { again(last) }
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
        VStack(spacing: 0) {
            ForEach(summary.lifts) { lift in
                if lift.id != summary.lifts.first?.id { Divider().overlay(Palette.separator).padding(.leading, 72) }
                NavigationLink(value: ExerciseScreen.Route(lift.id, day: key)) {
                    LiftRow(lift: lift, isBest: bests.contains(lift.id), change: changes[lift.id])
                }
                .buttonStyle(.plain)
                // The row lifts as its own card, so the menu reads as the pressed row's.
                .cardSurface()
                .contentShape(.contextMenuPreview, .rect(cornerRadius: Radius.xl))
                .contextMenu {
                    workoutActions(for: workoutsWith(lift), from: lift.id)
                }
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

    /// Each lift's day against its last session before the day: the day's
    /// first workout of it, so two workouts of one lift compare once.
    private func loadChanges() async {
        var found: [String: SessionChange] = [:]
        let start = Calendar.current.startOfDay(for: date)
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

    /// The day's workouts that logged this lift.
    private func workoutsWith(_ lift: DaySummary.Lift) -> [Workout] {
        workouts.filter { workout in lift.lines.contains { $0.id == workout.id } }
    }
}

extension DaySheet {
    /// The day's first lift, in the light it was done in.
    @ViewBuilder
    fileprivate var scene: some View {
        if let first = summary.lifts.first {
            SceneCard(
                first.id, title: Text("^[\(summary.lifts.count) lift](inflect: true)"),
                detail: workouts.map(\.startedAt).min().map { Text($0, format: .dateTime.hour().minute()) },
                size: .strip, light: TrailLight(at: workouts.map(\.startedAt).min() ?? date))
        }
    }

    @ViewBuilder
    fileprivate var notes: some View {
        let written = workouts.compactMap(\.note)
        if !written.isEmpty {
            VStack(alignment: .leading, spacing: Space.s2) {
                SectionLabel("Note")
                Card {
                    Text(verbatim: written.joined(separator: "\n\n"))
                        .font(.topsetBody)
                        .foregroundStyle(Palette.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}
