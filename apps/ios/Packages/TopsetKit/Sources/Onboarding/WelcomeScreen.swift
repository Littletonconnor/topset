import AuthenticationServices
import DesignSystem
import Store
import SwiftUI

/// The first screen: a stack of logged sets shaped like the icon, the
/// tagline, and the two ways in. Sign in with Apple is the main path; email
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
        VStack(alignment: .leading, spacing: 0) {
            WelcomeHero()
                .padding(.bottom, Space.s6)
            brand
                .padding(.horizontal, Space.s6)
            Spacer(minLength: Space.s6)
            buttons
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .background(Palette.bg)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .sensoryFeedback(.error, trigger: problem)
    }

    private var brand: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            HStack(spacing: 10) {
                StackMark(size: 30)
                Text(verbatim: "topset")
                    .font(.topsetWordmark)
                    .tracking(-1.2)
                    .foregroundStyle(Palette.ink)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Topset"))
            .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 0) {
                Text("Log the set.").foregroundStyle(Palette.ink)
                Text("Your AI does the rest.").foregroundStyle(Palette.ink2)
            }
            .font(.system(.largeTitle, weight: .heavy))
            .tracking(-0.8)
            .accessibilityElement(children: .combine)
        }
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            if let problem {
                Label(problem.title, systemImage: problem.symbol)
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            ZStack {
                SignInWithAppleButton(.signIn, onRequest: request, onCompletion: complete)
                    .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                    .opacity(signingIn ? 0 : 1)
                if signingIn { signingInLabel }
            }
            .frame(height: HitTarget.gym)
            .clipShape(.rect(cornerRadius: 18))
            SecondaryButton("Continue with email", systemImage: "envelope", action: onEmail)
                .opacity(signingIn ? 0.4 : 1)
                .disabled(signingIn)
            Text("By continuing you agree to the Terms and Privacy Policy.")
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
