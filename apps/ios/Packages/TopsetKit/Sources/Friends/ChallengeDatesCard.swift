import DesignSystem
import SwiftUI

/// "Starts" and "Ends" on a card, each with the native compact date picker:
/// tap a date and the iOS calendar opens on the days it can be.
struct ChallengeDatesCard: View {
    @Binding var dates: ChallengeDates

    var body: some View {
        VStack(spacing: 0) {
            DatePicker(
                "Starts", selection: Binding(get: { dates.from }, set: { dates.start(on: $0) }), in: dates.starts,
                displayedComponents: .date
            )
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            Divider().padding(.leading, Space.s4)
            DatePicker(
                "Ends", selection: Binding(get: { dates.to }, set: { dates.end(on: $0) }), in: dates.ends,
                displayedComponents: .date
            )
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
        }
        .datePickerStyle(.compact)
        .font(.topsetBody)
        .foregroundStyle(Palette.ink)
        .tint(Palette.accentText)
        .cardSurface()
    }
}
