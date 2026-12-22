import DesignSystem
import SwiftUI

/// Where History pushes a finished month's recap; `AppFeature` draws it.
public struct MonthRecapRoute: Hashable {
    /// The month's first day.
    public let month: Date
}

/// Under a finished month with workouts: one row that opens its recap.
struct MonthRecapRow: View {
    let month: Date

    var body: some View {
        NavigationLink(value: MonthRecapRoute(month: month)) {
            HStack(spacing: Space.s3) {
                Image(systemName: "calendar")
                    .inFixedShape()
                    .foregroundStyle(Palette.accent)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                Text("\(month.formatted(.dateTime.month(.wide))) recap")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s2)
            .frame(minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
    }
}
