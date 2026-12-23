import DesignSystem
import SwiftUI

/// The shape every setup step shares: a big title and one line on why it is
/// asked, the step's controls in an inset grouped list, one blue button in
/// the thumb zone, and Not now under it when the step can be skipped.
struct SetupScaffold<Content: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    /// The lift that suits the step, in the landscape behind its title.
    var scene: String?
    let primary: LocalizedStringKey
    var footnote: LocalizedStringKey?
    var secondary: LocalizedStringKey?
    var onSkip: (() -> Void)?
    var onSecondary: (() -> Void)?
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
                if let secondary, let onSecondary {
                    Button(secondary, action: onSecondary)
                        .font(.topsetHeadline)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                } else if let onSkip {
                    Button("Not now", action: onSkip)
                        .font(.topsetHeadline)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                }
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
