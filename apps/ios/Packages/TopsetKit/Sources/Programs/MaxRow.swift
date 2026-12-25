import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// One lift's max in a program written in percents: tap it to type another.
struct MaxRow: View {
    let plan: ProgramSpec
    let exerciseID: String
    /// The week whose weights the sheet shows as the number changes.
    let week: Int
    let onSave: (Double) -> Void

    @State private var isEditing = false

    var body: some View {
        Button {
            isEditing = true
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(exerciseID, size: 40)
                SideBySide {
                    Text(verbatim: Catalog.name(exerciseID)).font(.topsetBody).foregroundStyle(Palette.ink)
                } trailing: {
                    Text(verbatim: value).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                }
                Chevron()
            }
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isEditing) {
            MaxSheet(plan: plan, exerciseID: exerciseID, week: week, onSave: onSave)
        }
    }

    /// "315 lb", or where it will come from.
    private var value: String {
        plan.maxLb(of: exerciseID).map { loadLabel($0) } ?? String(localized: "After workout 1")
    }
}
