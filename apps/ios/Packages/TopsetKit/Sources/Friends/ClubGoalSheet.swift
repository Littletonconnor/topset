import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// This month's goal, typed in miles (kilometres on kilograms). Topset
/// suggested last month's distance plus 5%.
struct ClubGoalSheet: View {
    let club: ClubRecord
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @State private var metres: Double = 0
    @State private var sending = false
    @State private var refusal: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NumberField(
                        "Goal", value: $metres, unit: ClubText.unitSymbol(),
                        scale: 1 / DistanceUnit.long.symbol().metres, in: 1_000...10_000_000)
                } footer: {
                    Text(verbatim: refusal ?? "Everyone's distance this month counts toward it.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Goal for \(ClubText.monthName(club.month))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(sending ? "Saving" : "Save", action: save).disabled(sending)
                }
            }
            .onAppear { metres = club.goalM }
        }
    }

    private func save() {
        sending = true
        Task {
            let answer = await sync.setClubGoal(club.id, metres: metres)
            sending = false
            refusal = ClubSteps.problem(answer)
            if refusal == nil { dismiss() }
        }
    }
}
