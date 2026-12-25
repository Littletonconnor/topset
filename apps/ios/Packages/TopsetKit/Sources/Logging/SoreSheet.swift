import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// This hurts: where, then one lift that works the same muscle and spares it.
/// When nothing does, the lift stops for today and comes back lighter.
struct SoreSheet: View {
    let exercise: WorkoutExercise
    let onHold: (SoreAnswer) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var answer: SoreAnswer?

    private var lift: CatalogExercise? { Catalog.exercise(exercise.exerciseID) }

    private var spots: [PillChoice.Option] {
        guard let lift else { return [] }
        let muscle = SoreText.muscle(lift)
        return SoreSpot.spots(pattern: lift.movementPattern ?? "", mainMuscle: lift.primaryMuscles.first).map {
            PillChoice.Option(id: $0.rawValue, title: SoreText.title($0, muscle: muscle))
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    PillChoice("Where?", options: spots, selected: answer?.spot.rawValue, onPick: pick)
                    if let answer, let lift {
                        instead(answer)
                        Text(verbatim: SoreText.warning(answer, exercise: lift))
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s2)
            }
            .background(Palette.bg)
            .navigationTitle("This hurts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                if let answer {
                    PrimaryButton(answer.easier == nil ? "Stop this lift today" : "Swap it in") {
                        onHold(answer)
                        dismiss()
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private func instead(_ answer: SoreAnswer) -> some View {
        if let easier = answer.easier, let lift = Catalog.exercise(easier.id) {
            SceneCard(easier.id, title: Text(verbatim: lift.name), detail: Text(verbatim: easier.cue))
        } else {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("Let it rest today").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text("Next time it starts lighter and builds back up.")
                    .font(.topsetBody).foregroundStyle(Palette.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s4)
            .cardSurface()
            .accessibilityElement(children: .combine)
        }
    }

    private func pick(_ id: String?) {
        let spot = id.flatMap(SoreSpot.init(rawValue:))
        Motion.animate(.layout) {
            answer = spot.map { SoreAnswer($0, exerciseID: exercise.exerciseID, in: context) }
        }
    }
}
