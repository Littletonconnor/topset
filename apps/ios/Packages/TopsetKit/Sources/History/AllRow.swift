import DesignSystem
import SwiftUI

/// "All 15 rides": the last row of a list that shows only the latest, or a card of its own.
struct AllRow: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(verbatim: label).foregroundStyle(.tint)
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .font(.topsetBody)
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
