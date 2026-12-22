import DesignSystem
import SwiftUI

/// Add set or Add round, as the last line of the sets: a plus where a set's
/// number goes and its words where the figure goes, so it reads as the next
/// line and never competes with the check that logs.
struct AddSetLine: View {
    let title: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s3) {
                Image(systemName: "plus")
                    .font(.topsetLabel)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .frame(minWidth: SetBadge.size, minHeight: SetBadge.size)
                    .accessibilityHidden(true)
                Text(title).font(.topsetBody.weight(.medium))
                Spacer(minLength: 0)
            }
            .foregroundStyle(Palette.ink2)
            .padding(.leading, Space.s1)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
