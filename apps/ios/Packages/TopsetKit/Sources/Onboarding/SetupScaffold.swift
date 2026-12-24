import DesignSystem
import SwiftUI

/// The shape Topset's one-question pages share: a big title and one line on why
/// it is asked, the page's rows in an inset grouped list, and one blue button
/// in the thumb zone.
struct SetupScaffold<Content: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    /// The lift that suits the page, in the landscape behind its title.
    var scene: String?
    let primary: LocalizedStringKey
    var footnote: LocalizedStringKey?
    let onPrimary: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        Form {
            SetupTitle(title: Text(title), subtitle: Text(subtitle), scene: scene)
            content
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: Space.s2) {
                PrimaryButton(primary, action: onPrimary)
                if let footnote {
                    Text(footnote)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }
}
