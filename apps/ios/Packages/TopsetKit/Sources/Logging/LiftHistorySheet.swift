import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// A quick look back at one lift without leaving the workout, from its
/// History pill: the best estimated max and your last three sessions, so you
/// check and get back to lifting. See full history opens the lift's whole
/// page (charts, best weight for each rep count, every session) in the same
/// sheet, grown to full height.
struct LiftHistorySheet: View {
    let exercise: WorkoutExercise
    let links: WorkoutLinks

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var sessions: [PastSession]?
    @State private var best: Double?
    @State private var detent = PresentationDetent.medium
    @State private var showsAll = false

    var body: some View {
        NavigationStack {
            Group {
                if let sessions, sessions.isEmpty {
                    ContentUnavailableView {
                        Label("No history yet", glyph: "clock.arrow.circlepath")
                    } description: {
                        Text("After today, every session of \(exercise.name) shows here.")
                    }
                } else {
                    peek
                }
            }
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: exercise.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", glyph: "xmark") { dismiss() }
                }
            }
            .navigationDestination(isPresented: $showsAll) {
                links.content(.exerciseHistory(exerciseID: exercise.exerciseID)) { _ in }
            }
        }
        .presentationDetents([.medium, .large], selection: $detent)
        .task(id: exercise.id) {
            let history = await ExerciseHistoryQuery.load(exercise.exerciseID, from: context.container)
            best = history.bestE1RMLb
            sessions = PastSession.recent(from: history, before: exercise.workout?.startedAt ?? .now, limit: 3)
        }
    }

    private var peek: some View {
        List {
            if let best {
                Section {
                    HStack(spacing: Space.s3) {
                        ExerciseIcon(exercise.exerciseID, size: 40)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Best est. 1RM").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            Text(verbatim: loadLabel(best, whole: true))
                                .font(.system(.title2, design: .rounded, weight: .bold)).monospacedDigit()
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .listRowBackground(Palette.surface1)
                }
            }
            Section {
                ForEach(sessions ?? []) { session in
                    PastSessionRow(session: session)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Palette.surface1)
                }
            } header: {
                SectionLabel("Last sessions")
            }
            Section {
                Button {
                    detent = .large
                    showsAll = true
                } label: {
                    Label("See full history", glyph: "chart.line.uptrend.xyaxis")
                        .foregroundStyle(Palette.accentText)
                }
                .listRowBackground(Palette.surface1)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }
}
