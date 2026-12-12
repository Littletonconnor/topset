import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// What you lifted on one day: each exercise once with its sets as chips, and
/// the workout names on one quiet line. Tap an exercise for its history; ⋯
/// adds a note or deletes a workout. Reads the phone's database only.
struct DaySheet: View {
    let key: String
    let date: Date

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var workouts: [Workout]
    @Query private var stats: [ExerciseStats]
    @State private var path: [ExerciseScreen.Route] = []
    @State private var detent: PresentationDetent = .medium
    @State private var deleting: Workout?
    /// The workout whose note is being typed.
    @State private var noting: Workout?
    @State private var note = ""
    /// Made when the day's workouts change, so drawing only reads.
    @State private var summary = DaySummary([])
    /// Exercises whose best estimated max ever was set on this day.
    @State private var bests: Set<String> = []

    init(key: String, date: Date) {
        self.key = key
        self.date = date
        _workouts = Query(WorkoutQuery.completed(onDay: key))
    }

    var body: some View {
        dialogs(on: content)
    }

    private var content: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    lifts
                    notes
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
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
        .presentationDetents([.medium, .large], selection: $detent)
        .presentationDragIndicator(.visible)
        .onChange(of: path.isEmpty) { _, isEmpty in
            if !isEmpty { detent = .large }
        }
        .onChange(of: workouts.isEmpty) { _, isEmpty in
            if isEmpty { dismiss() }
        }
        .onChange(of: workouts.map { "\($0.id):\($0.rev)" }, initial: true) {
            summary = DaySummary(workouts.map(DaySummary.Entry.init))
        }
        .onChange(of: stats.map(\.bestAt), initial: true) {
            let onDay = stats.filter { $0.bestAt.map { LocalDate.string(for: $0) == key } ?? false }
            bests = Set(onDay.map(\.exerciseID))
        }
    }

    /// Delete asks first; the note is typed in an alert.
    private func dialogs(on content: some View) -> some View {
        content
            .confirmationDialog(
                deleting.map { "Delete the \($0.name) workout started at \(time($0))?" } ?? "",
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                titleVisibility: .visible,
                presenting: deleting
            ) { workout in
                Button("Delete workout", role: .destructive) { WorkoutLog(context: context).delete(workout) }
            } message: { _ in
                Text("Its sets leave your history and your AI's record. This can't be undone.")
            }
            .alert(
                noting?.note == nil ? "Add a note" : "Edit note",
                isPresented: Binding(get: { noting != nil }, set: { if !$0 { noting = nil } }),
                presenting: noting
            ) { workout in
                TextField("Note", text: $note, axis: .vertical)
                Button("Save") { WorkoutLog(context: context).saveNote(note, on: workout) }
                Button("Cancel", role: .cancel) {}
            }
    }

    /// "Today", "Yesterday", else "Friday, December 11".
    private var title: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return String(localized: "Today") }
        if calendar.isDateInYesterday(date) { return String(localized: "Yesterday") }
        return date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }

    private var lifts: some View {
        VStack(spacing: 0) {
            ForEach(summary.lifts) { lift in
                if lift.id != summary.lifts.first?.id { Divider().overlay(Palette.separator).padding(.leading, 74) }
                NavigationLink(value: ExerciseScreen.Route(lift.id, day: key)) {
                    LiftRow(lift: lift, isBest: bests.contains(lift.id))
                }
                .buttonStyle(.plain)
                .contextMenu {
                    ForEach(workouts.filter { workout in lift.lines.contains { $0.id == workout.id } }) { workout in
                        Button("Delete \(workout.name)", systemImage: "trash", role: .destructive) {
                            deleting = workout
                        }
                    }
                }
            }
        }
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }

    @ViewBuilder
    private var notes: some View {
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

    private var menu: some View {
        Menu("More", systemImage: "ellipsis") {
            ForEach(workouts) { workout in
                Button {
                    note = workout.note ?? ""
                    noting = workout
                } label: {
                    Label {
                        Text(workout.note == nil ? "Add a note" : "Edit note")
                        if workouts.count > 1 { Text("\(workout.name) · \(time(workout))") }
                    } icon: {
                        Image(systemName: "square.and.pencil")
                    }
                }
            }
            Section {
                ForEach(workouts) { workout in
                    Button(role: .destructive) {
                        deleting = workout
                    } label: {
                        Label {
                            Text("Delete \(workout.name)")
                            Text("Started \(time(workout)) · \(setsText(workout))")
                        } icon: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
        }
    }

    private func time(_ workout: Workout) -> String {
        workout.startedAt.formatted(date: .omitted, time: .shortened)
    }

    /// "4 sets": working sets logged in the workout.
    private func setsText(_ workout: Workout) -> String {
        let count = workout.exercises.flatMap(\.sets).filter { $0.isLogged && $0.type != .warmup }.count
        return count == 1 ? "1 set" : "\(count) sets"
    }
}
