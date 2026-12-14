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
            onDelete: { WorkoutLog(context: context).delete($0) }
        )
    }

    var menu: some View {
        MoreMenu {
            againButtons
            noteButtons
            Section {
                ForEach(workouts) { workout in
                    Button(role: .destructive) {
                        deletingFrom = nil
                        deleting = workout
                    } label: {
                        Label {
                            Text("Delete \(workout.name)")
                            Text(labels[workout.id]?.detail ?? "")
                        } icon: {
                            Image(glyph: "trash")
                        }
                    }
                }
            }
        }
        .modifier(deleteDialog(from: nil))
    }

    /// Do this again, one per workout that day.
    private var againButtons: some View {
        ForEach(workouts) { workout in
            Button {
                again(workout)
            } label: {
                Label {
                    Text("Do this again")
                    if workouts.count > 1 {
                        Text("\(workout.name) · \(labels[workout.id]?.time ?? "")")
                    } else {
                        Text("Same lifts, today’s targets")
                    }
                } icon: {
                    Image(glyph: "play")
                }
            }
        }
    }

    /// Add or edit a note, one per workout that day.
    private var noteButtons: some View {
        ForEach(workouts) { workout in
            Button {
                note = workout.note ?? ""
                noting = workout
            } label: {
                Label {
                    Text(workout.note == nil ? "Add a note" : "Edit note")
                    if workouts.count > 1 { Text("\(workout.name) · \(labels[workout.id]?.time ?? "")") }
                } icon: {
                    Image(glyph: "square.and.pencil")
                }
            }
        }
    }

    func time(_ workout: Workout) -> String {
        workout.startedAt.formatted(date: .omitted, time: .shortened)
    }

    /// "4 sets": working sets logged in the workout.
    func setsText(_ workout: Workout) -> String {
        let count = workout.exercises.flatMap(\.sets).filter { $0.isLogged && $0.type != .warmup }.count
        return count == 1 ? "1 set" : "\(count) sets"
    }
}

/// "Delete the Push workout started at 8:02?", pointed at what asked.
struct DeleteWorkoutDialog: ViewModifier {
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
        } message: { _ in
            Text("Its sets leave your history and your AI's record. This can't be undone.")
        }
    }
}
