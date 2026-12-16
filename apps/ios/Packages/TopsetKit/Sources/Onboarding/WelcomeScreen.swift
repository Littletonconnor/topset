import AuthenticationServices
import DesignSystem
import Store
import SwiftUI

/// The first screen, pared back: three logged sets stacked into the icon,
/// the tagline, and the two ways in. Sign in with Apple is the main path; email
/// with a 6-digit code is the fallback. Both create an account or open one, so
/// there is no separate sign-up.
struct WelcomeScreen: View {
    let signIn: any SignInService
    let onSignedIn: (SignInIdentity) -> Void
    let onEmail: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var signingIn = false
    @State private var problem: SignInError?
    /// Made fresh for each Apple request; its raw value goes to sign-in.
    @State private var nonce = AppleNonce()

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: Space.s6)
            WelcomeHero()
                .padding(.horizontal, Space.s4)
            Spacer(minLength: Space.s6)
            headline
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            buttons
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .background(Palette.bg)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .cue(.error, trigger: problem)
    }

    private var headline: some View {
        VStack(spacing: 0) {
            Text("Log the set.").foregroundStyle(Palette.ink)
            Text("Your AI does the rest.").foregroundStyle(Palette.ink2)
        }
        .font(.topsetLargeTitle)
        .tracking(-0.8)
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            if let problem {
                Label(problem.title, systemImage: problem.symbol)
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity)
            }
            ZStack {
                SignInWithAppleButton(.signIn, onRequest: request, onCompletion: complete)
                    .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                    // Apple's button keeps the style it was made with, so a
                    // scheme change after launch (Appearance › Dark) remakes it.
                    .id(colorScheme)
                    .opacity(signingIn ? 0 : 1)
                if signingIn { signingInLabel }
            }
            .frame(height: HitTarget.button)
            .clipShape(.rect(cornerRadius: 18))
            SecondaryButton("Continue with email", systemImage: "envelope", action: onEmail)
                .opacity(signingIn ? 0.4 : 1)
                .disabled(signingIn)
            // Literal links: Markdown in a string key opens them in Safari.
            Text(
                "By continuing you agree to the [Terms](https://mcp.gettopset.app/terms) and [Privacy Policy](https://mcp.gettopset.app/privacy)."
            )
            .font(.caption)
            .foregroundStyle(Palette.ink2)
            .multilineTextAlignment(.center)
            .padding(.top, Space.s1)
        }
    }

    /// Shown in place of Apple's button while Topset opens the account.
    private var signingInLabel: some View {
        let ink: Color = colorScheme == .dark ? .black : .white
        return HStack(spacing: 10) {
            StackLoader(tint: ink)
            Text("Signing in…").font(.topsetHeadline).foregroundStyle(ink)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(colorScheme == .dark ? Color.white : Color.black)
        .accessibilityElement(children: .combine)
    }

    private func request(_ request: ASAuthorizationAppleIDRequest) {
        request.requestedScopes = [.fullName, .email]
        nonce = AppleNonce()
        request.nonce = nonce.hashed
    }

    private func complete(_ result: Result<ASAuthorization, any Error>) {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else { return }
            Task { await finish(credential) }
        case .failure(let error as ASAuthorizationError) where error.code == .canceled:
            // Cancelling is a choice, not an error: Welcome stays as it was.
            problem = nil
        case .failure:
            problem = .failed
        }
    }

    private func finish(_ credential: ASAuthorizationAppleIDCredential) async {
        problem = nil
        signingIn = true
        defer { signingIn = false }
        do {
            try await signIn.signInWithApple(identityToken: credential.identityToken, nonce: nonce.raw)
            onSignedIn(
                SignInIdentity(
                    name: SignInIdentity.name(from: credential.fullName),
                    email: credential.email,
                    appleUserID: credential.user
                )
            )
        } catch {
            problem = error
        }
    }
}

#Preview("Dark") {
    NavigationStack {
        WelcomeScreen(signIn: OnDeviceSignIn(), onSignedIn: { _ in }, onEmail: {})
    }
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    NavigationStack {
        WelcomeScreen(signIn: OnDeviceSignIn(), onSignedIn: { _ in }, onEmail: {})
    }
    .preferredColorScheme(.light)
}
