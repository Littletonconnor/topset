import DesignSystem
import Store
import SwiftUI
import Training

/// The sheet's ⋯ menu and the dialogs it opens.
extension PastWorkoutSheet {
    /// The note is typed in an alert, centred like every alert.
    func dialogs(on content: some View) -> some View {
        content
            .alert(
                workout?.note == nil ? "Add a note" : "Edit note", isPresented: $isNoting, presenting: workout
            ) { workout in
                TextField("Note", text: $note, axis: .vertical)
                Button("Save") { WorkoutLog(context: context).saveNote(note, on: workout) }
                Button("Cancel", role: .cancel) {}
            }
    }

    /// Delete asks first, on what asked: the ⋯ menu (`source` nil) or a lift row's long press.
    func deleteDialog(from source: String?) -> DeleteWorkoutDialog {
        DeleteWorkoutDialog(
            workout: isDeleting && deletingFrom == source ? workout : nil,
            time: { $0.startedAt.formatted(date: .omitted, time: .shortened) },
            onCancel: { isDeleting = false },
            onDelete: { workout in
                let log = WorkoutLog(context: context)
                let lifts = log.delete(workout)
                Task { await log.refigure(lifts) }
            }
        )
    }

    var menu: some View {
        MoreMenu { workoutActions(from: nil) }
            .modifier(deleteDialog(from: nil))
    }

    /// Edit sets, its note, Share workout and Delete workout; Do this again is the button at the foot.
    /// The ⋯ and each lift's long press hold the same.
    @ViewBuilder
    func workoutActions(from source: String?) -> some View {
        if let workout {
            Section {
                Button("Edit sets", systemImage: "slider.horizontal.3") { editing = workout }
                Button(workout.note == nil ? "Add a note" : "Edit note", systemImage: "square.and.pencil") {
                    note = workout.note ?? ""
                    isNoting = true
                }
                Button("Share workout", systemImage: "square.and.arrow.up") { startSharing(workout) }
            }
            Section {
                Button("Delete workout", systemImage: "trash", role: .destructive) {
                    deletingFrom = source
                    isDeleting = true
                }
            }
        }
    }

    /// A past workout's share picture, a PR tag on each lift whose best was set that day.
    private func startSharing(_ workout: Workout) {
        let marked = bests.filter { changes[$0]?.marksRecord(true) ?? false }
        sharing = .workout(WorkoutShare.moment(of: workout, bests: marked))
    }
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
