import DesignSystem
import SwiftUI

/// The shape every setup step shares: a big title and one line on why it is
/// asked, the step's controls in an inset grouped list, one volt button in
/// the thumb zone, and Skip in the navigation bar when the step can be skipped.
struct SetupScaffold<Content: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let primary: LocalizedStringKey
    var footnote: LocalizedStringKey?
    var secondary: LocalizedStringKey?
    var onSkip: (() -> Void)?
    var onSecondary: (() -> Void)?
    let onPrimary: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        Form {
            SetupTitle(title: Text(title), subtitle: Text(subtitle))
            content
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let onSkip {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Skip", action: onSkip)
                }
            }
        }
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: Space.s2) {
                PrimaryButton(primary, action: onPrimary)
                if let secondary, let onSecondary {
                    Button(secondary, action: onSecondary)
                        .font(.topsetHeadline)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                }
                if let footnote {
                    Text(footnote)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink3)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }
}
