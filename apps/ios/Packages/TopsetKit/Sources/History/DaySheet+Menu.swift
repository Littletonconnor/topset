import DesignSystem
import Store
import SwiftUI
import Training

/// The day sheet's ⋯ menu and the dialogs it opens.
extension DaySheet {
    /// Delete asks first; the note is typed in an alert.
    func dialogs(on content: some View) -> some View {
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

    var menu: some View {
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

    func time(_ workout: Workout) -> String {
        workout.startedAt.formatted(date: .omitted, time: .shortened)
    }

    /// "4 sets": working sets logged in the workout.
    func setsText(_ workout: Workout) -> String {
        let count = workout.exercises.flatMap(\.sets).filter { $0.isLogged && $0.type != .warmup }.count
        return count == 1 ? "1 set" : "\(count) sets"
    }
}
