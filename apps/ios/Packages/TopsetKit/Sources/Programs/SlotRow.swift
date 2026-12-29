import Contracts
import DesignSystem
import Store
import SwiftUI

/// An exercise in a plan: its drawing, name and prescription.
struct SlotRow: View {
    let prescription: Prescription
    var pairedWith: String?

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(prescription.exerciseID, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(prescription.exerciseID))
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                DottedText(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                if let pairedWith {
                    Text(verbatim: "Superset with \(pairedWith)")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }

    /// "3 × 6–8 · start 185 lb · drop set ×2 · rest 2:30".
    var detail: String {
        var parts = [PlanText.setsAndReps(prescription)]
        if let load = PlanText.load(prescription) {
            parts.append(prescription.isSetBySet ? load : "start \(load)")
        }
        if let style = PlanText.style(prescription) { parts.append(style) }
        let rest = prescription.restSeconds ?? Catalog.defaultRest(prescription.exerciseID)
        parts.append("rest \(PlanText.rest(rest))")
        if !prescription.byWeek.isEmpty { parts.append(String(localized: "changes by week")) }
        return parts.joined(separator: " · ")
    }
}
