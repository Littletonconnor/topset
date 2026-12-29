import DesignSystem
import Store
import SwiftUI

/// The first screen, pared back: a bar loading itself, the tagline, and the ways in. Sign in with Apple is the main path; email
/// with a 6-digit code is the fallback. Both create an account or open one, so
/// there is no separate sign-up. Start without an account keeps training on
/// this iPhone until the lifter signs in from You › Account.
struct WelcomeScreen: View {
    let signIn: any SignInService
    let invite: InviteRow
    let onSignedIn: (SignInIdentity) -> Void
    let onEmail: () -> Void
    let onWithout: () -> Void

    var body: some View {
        // Scrolls once the text is too large for one screen, so every way in keeps its whole label.
        ViewThatFits(in: .vertical) {
            page
            ScrollView { page }
        }
        .background { SkyFade().ignoresSafeArea() }
        .toolbarVisibility(.hidden, for: .navigationBar)
    }

    private var page: some View {
        VStack(spacing: 0) {
            Spacer(minLength: Space.s6)
            WelcomeHero()
            Spacer(minLength: Space.s6)
            headline
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            invite
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s4)
            SignInButtons(signIn: signIn, onSignedIn: onSignedIn, onEmail: onEmail, onWithout: onWithout)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private var headline: some View {
        VStack(spacing: 0) {
            Text("Log the set.").foregroundStyle(Palette.ink)
            Text("Know what's next.").foregroundStyle(Palette.ink2)
        }
        .font(.topsetLargeTitle)
        .tracking(-0.8)
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

#Preview("Dark") {
    NavigationStack {
        WelcomeScreen(
            signIn: OnDeviceSignIn(), invite: InviteRow(isSaved: false, onPaste: { _ in false }), onSignedIn: { _ in },
            onEmail: {}, onWithout: {})
    }
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    NavigationStack {
        WelcomeScreen(
            signIn: OnDeviceSignIn(), invite: InviteRow(isSaved: false, onPaste: { _ in false }), onSignedIn: { _ in },
            onEmail: {}, onWithout: {})
    }
    .preferredColorScheme(.light)
}
