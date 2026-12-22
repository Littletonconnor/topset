import DesignSystem
import Store
import SwiftUI
import Training

/// One lift's starting e1RM: "Barbell Bench Press · 245 lb", with the set
/// behind it ("225 × 3 @ 9") before importing.
struct ImportStartingRow: View {
    let number: HistoryImporter.StartingNumber
    let showsSet: Bool

    /// "225 × 3 @ 9": the set the estimate comes from.
    private var setText: String {
        HouseText.set(loadLb: number.loadLb, reps: number.reps, rpe: number.rpe)
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(number.exerciseID, size: 36)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: number.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: showsSet ? setText : "Est. max")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            } trailing: {
                Text(verbatim: "\(HouseText.load(number.e1rmLb, whole: true)) \(WeightUnit.current.symbol)")
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                    .monospacedDigit()
            }
        }
        .accessibilityElement(children: .combine)
    }
}
