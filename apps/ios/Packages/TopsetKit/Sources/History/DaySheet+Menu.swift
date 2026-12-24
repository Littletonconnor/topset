import DesignSystem
import Store
import SwiftUI
import Training

/// The day sheet's ⋯ menu and the dialogs it opens.
extension DaySheet {
    /// The note is typed in an alert, centred like every alert.
    func dialogs(on content: some View) -> some View {
        content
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

    /// Delete asks first, on what asked: the ⋯ menu (`source` nil) or a lift row's long press.
    func deleteDialog(from source: String?) -> DeleteWorkoutDialog {
        DeleteWorkoutDialog(
            workout: deletingFrom == source ? deleting : nil,
            time: time,
            onCancel: { deleting = nil },
            onDelete: { workout in
                let log = WorkoutLog(context: context)
                let lifts = log.delete(workout)
                Task { await log.refigure(lifts) }
            }
        )
    }

    var menu: some View {
        MoreMenu { workoutActions(for: workouts, from: nil) }
            .modifier(deleteDialog(from: nil))
    }

    /// Each workout's actions once: Edit sets, Do this again, its note, Share workout, Delete workout.
    /// With two or more workouts each gets its own titled group, "Squat ·
    /// 10:02 AM · 4 sets", so two workouts with one name still read apart.
    /// The ⋯ menu passes every workout of the day; a lift row passes the ones
    /// it is in.
    @ViewBuilder
    func workoutActions(for list: [Workout], from source: String?) -> some View {
        if list.count == 1, let workout = list.first {
            Section {
                editButton(workout)
                // The button under the sets starts the day's only workout.
                if workouts.count > 1 { againButton(workout) }
                noteButton(workout)
                shareButton(workout)
            }
            Section { deleteButton(workout, from: source) }
        } else {
            ForEach(list) { workout in
                Section {
                    editButton(workout)
                    againButton(workout)
                    noteButton(workout)
                    shareButton(workout)
                    deleteButton(workout, from: source)
                } header: {
                    Text(verbatim: labels[workout.id] ?? workout.name)
                }
            }
        }
    }

    private func editButton(_ workout: Workout) -> some View {
        Button("Edit sets", systemImage: "slider.horizontal.3") { editing = workout }
    }

    private func againButton(_ workout: Workout) -> some View {
        Button("Do this again", systemImage: "play") { again(workout) }
    }

    private func noteButton(_ workout: Workout) -> some View {
        Button(workout.note == nil ? "Add a note" : "Edit note", systemImage: "square.and.pencil") {
            note = workout.note ?? ""
            noting = workout
        }
    }

    private func shareButton(_ workout: Workout) -> some View {
        Button("Share workout", systemImage: "square.and.arrow.up") { startSharing(workout) }
    }

    /// A past workout's share picture, a PR tag on each lift whose best was set that day.
    func startSharing(_ workout: Workout) {
        let marked = bests.filter { changes[$0]?.marksRecord(true) ?? false }
        sharing = .workout(WorkoutShare.moment(of: workout, bests: marked))
    }

    private func deleteButton(_ workout: Workout, from source: String?) -> some View {
        Button("Delete workout", systemImage: "trash", role: .destructive) {
            deletingFrom = source
            deleting = workout
        }
    }

    func time(_ workout: Workout) -> String {
        workout.startedAt.formatted(date: .omitted, time: .shortened)
    }

    /// "4 sets": working sets logged in the workout.
    func setsText(_ workout: Workout) -> String { DeleteWorkoutDialog.setCount(workout) }
}

/// "Delete the Push workout started at 8:02?", pointed at what asked.
struct DeleteWorkoutDialog: ViewModifier {
    /// "4 sets": the working sets the delete takes with it.
    static func setCount(_ workout: Workout) -> String {
        let count = workout.exercises.flatMap(\.sets).filter { $0.isLogged && $0.type.isWork }.count
        return count == 1 ? "1 set" : "\(count) sets"
    }

    /// "Its 4 sets leave your history and your AI's record. This can't be undone."
    static func message(_ workout: Workout) -> String {
        let sets = setCount(workout)
        let verb = sets == "1 set" ? "leaves" : "leave"
        return "Its \(sets) \(verb) your history and your AI's record. This can't be undone."
    }

    let workout: Workout?
    let time: (Workout) -> String
    let onCancel: () -> Void
    let onDelete: (Workout) -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog(
            workout.map { "Delete the \($0.name) workout started at \(time($0))?" } ?? "",
            isPresented: Binding(get: { workout != nil }, set: { if !$0 { onCancel() } }),
            titleVisibility: .visible,
            presenting: workout
        ) { workout in
            Button("Delete workout", role: .destructive) { onDelete(workout) }
        } message: { workout in
            Text(verbatim: Self.message(workout))
        }
    }
}
