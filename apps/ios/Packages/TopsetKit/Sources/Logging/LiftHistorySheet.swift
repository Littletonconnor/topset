import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Every earlier session of one lift, newest first, without leaving the
/// workout: the sets, how hard they were, and the estimated max.
struct LiftHistorySheet: View {
    let exercise: WorkoutExercise

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var sessions: [PastSession]?

    var body: some View {
        NavigationStack {
            Group {
                if let sessions, sessions.isEmpty {
                    ContentUnavailableView {
                        Label("No history yet", systemImage: "clock.arrow.circlepath")
                    } description: {
                        Text("After today, every session of \(exercise.name) shows here.")
                    }
                } else {
                    List {
                        Section {
                            ForEach(sessions ?? []) { session in
                                PastSessionRow(session: session)
                                    .listRowInsets(EdgeInsets())
                                    .listRowBackground(Palette.surface1)
                            }
                        } header: {
                            SectionLabel("Every session")
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: exercise.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .task(id: exercise.id) {
            let history = await ExerciseHistoryQuery.load(exercise.exerciseID, from: context.container)
            sessions = PastSession.recent(from: history, before: exercise.workout?.startedAt ?? .now, limit: 50)
        }
    }
}
