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
        SceneCard(
            prescription.exerciseID, title: Text(verbatim: Catalog.name(prescription.exerciseID)),
            detail: Text(verbatim: [line, last].compactMap(\.self).joined(separator: "\n")).monospacedDigit(),
            size: .strip)
    }
}
