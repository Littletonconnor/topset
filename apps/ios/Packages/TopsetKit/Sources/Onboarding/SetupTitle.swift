import DesignSystem
import SwiftUI

/// A setup screen's big title and the line under it, as the first section of
/// its list, so it scrolls with the content. With a `scene` they stand over
/// the lifter in the landscape; a step whose choices are pictures has none.
struct SetupTitle: View {
    let title: Text
    let subtitle: Text
    /// The lift that suits the step.
    var scene: String?
    /// The AI app the step is about, whose mark leads the title.
    var client: String?

    var body: some View {
        Section {
            EmptyView()
        } header: {
            Group {
                if let scene {
                    SceneCard(scene, title: title, detail: subtitle) {
                        if let client { AIMark(client: client, size: 40) }
                    }
                } else {
                    VStack(alignment: .leading, spacing: Space.s2) {
                        title
                            .font(.topsetLargeTitle)
                            .foregroundStyle(Palette.ink)
                            .accessibilityAddTraits(.isHeader)
                        subtitle
                            .font(.topsetCallout)
                            .foregroundStyle(Palette.ink2)
                    }
                }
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
