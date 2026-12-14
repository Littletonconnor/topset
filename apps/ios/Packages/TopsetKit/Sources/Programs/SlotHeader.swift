import Contracts
import DesignSystem
import Store
import SwiftUI

/// The exercise a sheet changes: its drawing, name, and a line on what it
/// is now ("Was 3 × 8–10 · rest 2:30"), with the last time it was done.
struct SlotHeader: View {
    let prescription: Prescription
    let line: String
    var last: String?

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(prescription.exerciseID, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(prescription.exerciseID))
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: line).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                if let last {
                    Text(verbatim: last).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }
}
