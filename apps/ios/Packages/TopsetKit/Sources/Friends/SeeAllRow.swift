import DesignSystem
import SwiftUI

/// The "See all" row closing a shortened card: a label, a count and a chevron.
struct SeeAllRow<Route: Hashable>: View {
    let title: String
    let route: Route

    var body: some View {
        NavigationLink(value: route) {
            HStack {
                Text(verbatim: title)
                    .font(.topsetBody)
                    .foregroundStyle(.tint)
                Spacer(minLength: 0)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
