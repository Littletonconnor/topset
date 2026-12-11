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
            .padding(.bottom, Space.s2)
        }
    }
}
