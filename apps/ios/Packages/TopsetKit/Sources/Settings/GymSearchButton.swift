import DesignSystem
import SwiftUI

/// Where to search on a page that opens on a sky: it looks like the field that a tap on it brings up.
struct GymSearchButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s2) {
                Image(systemName: "magnifyingglass")
                Text("Search exercises")
                Spacer(minLength: 0)
            }
            .font(.topsetBody)
            .foregroundStyle(Palette.ink2)
            .padding(.horizontal, Space.s3)
            .frame(minHeight: HitTarget.min)
            .background(Palette.fillControl, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }
}
