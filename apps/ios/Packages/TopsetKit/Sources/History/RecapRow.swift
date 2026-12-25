import DesignSystem
import Store
import SwiftUI

/// Where History pushes a finished month's or year's recap; `AppFeature` draws it.
struct RecapRoute: Hashable {
    let period: RecapPeriod
}

/// Under a finished month with workouts: one row that opens its recap, and
/// under December a second for the year's. A new lifter's first month has one too.
struct RecapRow<Route: Hashable>: View {
    let title: String
    let route: Route

    var body: some View {
        NavigationLink(value: route) {
            HStack(spacing: Space.s3) {
                Image(systemName: "calendar")
                    .inFixedShape()
                    .foregroundStyle(Palette.accent)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                Text(verbatim: title)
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

extension RecapRow where Route == RecapRoute {
    init(period: RecapPeriod) {
        let name =
            switch period {
            case .month(let start): start.formatted(.dateTime.month(.wide))
            case .year(let start): start.formatted(.dateTime.year())
            }
        self.init(title: String(localized: "\(name) recap"), route: RecapRoute(period: period))
    }
}
