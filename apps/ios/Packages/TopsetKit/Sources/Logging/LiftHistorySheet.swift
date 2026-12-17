import DesignSystem
import Store
import SwiftUI
import Training

/// A quick look back at one lift without leaving the workout, from its
/// History pill: today's sets against last time, every session on one scale,
/// progress and records, drawn by History so it matches the lift's page. See full history
/// opens the whole page in the same sheet, grown to full height.
struct LiftHistorySheet: View {
    let exercise: WorkoutExercise
    let links: WorkoutLinks

    @Environment(\.dismiss) private var dismiss
    @State private var detent = PresentationDetent.medium
    @State private var showsAll = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s3) {
                    links.content(peek) { _ in }
                    Button {
                        detent = .large
                        showsAll = true
                    } label: {
                        HStack {
                            Text("See full history").foregroundStyle(.tint)
                            Spacer(minLength: Space.s2)
                            Chevron()
                        }
                        .font(.topsetBody)
                        .padding(.horizontal, Space.s4)
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .cardSurface()
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: exercise.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .navigationDestination(isPresented: $showsAll) {
                links.content(.exerciseHistory(exerciseID: exercise.exerciseID)) { _ in }
            }
        }
        .presentationDetents([.medium, .large], selection: $detent)
    }

    /// History's half-sheet view of this lift, with the sets logged so far today.
    private var peek: WorkoutLink {
        .liftPeek(
            exerciseID: exercise.exerciseID, before: exercise.workout?.startedAt ?? .now,
            today: exercise.orderedSets.filter(\.isLogged).map(\.input))
    }
}
