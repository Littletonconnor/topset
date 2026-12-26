import DesignSystem
import SwiftUI

/// The top of the week's answer: what it is, and its proof in words.
struct CoachHeader: View {
    let title: String
    let lead: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: title).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: lead).font(.topsetBody).foregroundStyle(Palette.ink2)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, Space.s2)
    }
}
