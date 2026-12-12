import DesignSystem
import SwiftUI

/// A setup screen's big title and the line under it, as the first section of
/// its list, so it scrolls with the content.
struct SetupTitle: View {
    let title: Text
    let subtitle: Text

    var body: some View {
        Section {
            EmptyView()
        } header: {
            VStack(alignment: .leading, spacing: Space.s2) {
                title
                    .font(.system(.largeTitle, weight: .heavy))
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                subtitle
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink2)
            }
            .textCase(nil)
            .listRowInsets(EdgeInsets())
            .padding(.top, Space.s2)
        }
        // The title's section has no rows, so the list's usual gap after a
        // section would sit between the subtitle and the first card.
        .listSectionSpacing(Space.s4)
    }
}
