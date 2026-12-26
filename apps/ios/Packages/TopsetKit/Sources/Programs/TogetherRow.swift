import DesignSystem
import Store
import SwiftUI

/// How the week stands with the friends on the program, "Maya is one ahead" over the last workout one of them
/// did. It opens the week side by side.
struct TogetherRow: View {
    let week: TogetherWeek

    var body: some View {
        HStack(spacing: Space.s3) {
            // Overlapping, so three friends take no more room than their words can spare.
            HStack(spacing: -Space.s2) {
                ForEach(week.friends) { friend in
                    FriendFace(
                        id: friend.id, name: friend.name ?? "", size: 40, color: PlateColor(place: friend.place))
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: TogetherText.title(week)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: TogetherText.detail(week)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .maxLines(2)
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Opens your week side by side"))
    }
}
