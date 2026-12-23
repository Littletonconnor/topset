import DesignSystem
import SwiftUI

/// One topic of You › Guide: what to do, a picture of it, and where it is.
struct GuideTopicScreen: View {
    let topic: GuideTopic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(verbatim: topic.heading)
                        .font(.topsetLargeTitle)
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: String(localized: topic.text))
                        .font(.topsetBody)
                        .foregroundStyle(Palette.ink2)
                }
                // The words above say all of it, so VoiceOver goes on to the way there.
                GuidePictureView(picture: topic.picture)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s2) {
                    SectionLabel("Where to find it").padding(.horizontal, Space.s4)
                    Card {
                        Text(verbatim: String(localized: topic.place))
                            .font(.topsetBody)
                            .foregroundStyle(Palette.ink)
                            .accessibilityLabel(Text(verbatim: Self.spoken(String(localized: topic.place))))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .titleOnScroll(topic.heading)
    }

    /// "You › Your data" as VoiceOver should say it: "You, then Your data".
    static func spoken(_ place: String) -> String {
        place.replacingOccurrences(of: "⋯", with: String(localized: "the menu button"))
            .replacingOccurrences(of: "+", with: String(localized: "the add button"))
            .replacingOccurrences(of: " › ", with: String(localized: ", then "))
    }
}
