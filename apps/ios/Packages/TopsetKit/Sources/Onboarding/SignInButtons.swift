import AuthenticationServices
import DesignSystem
import Store
import SwiftUI

/// Sign in with Apple, then Continue with email, and the terms line: the
/// ways in on Welcome and on the sign-in sheet a lifter without an account
/// opens later. Apple's sheet runs here; email hands over to the caller.
struct SignInButtons: View {
    let signIn: any SignInService
    let onSignedIn: (SignInIdentity) -> Void
    let onEmail: () -> Void
    /// Welcome's Start without an account, under email; nil on the sheet.
    var onWithout: (() -> Void)?

    @Environment(\.colorScheme) private var colorScheme
    @State private var signingIn = false
    @State private var problem: SignInError?
    /// Made fresh for each Apple request; its raw value goes to sign-in.
    @State private var nonce = AppleNonce()

    var body: some View {
        VStack(spacing: 10) {
            if let problem, case .otherAccount = problem {
                SignInProblem(error: problem)
            } else if let problem {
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
            if let onWithout {
                Button("Start without an account", action: onWithout)
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                    .disabled(signingIn)
            }
            // Literal links: Markdown in a string key opens them in Safari.
            Text(
                "By continuing you agree to the [Terms](https://mcp.gettopset.app/terms) and [Privacy Policy](https://mcp.gettopset.app/privacy)."
            )
            .font(.caption)
            .foregroundStyle(Palette.ink2)
            .multilineTextAlignment(.center)
            .padding(.top, Space.s1)
        }
        .cue(.error, trigger: problem)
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
            // Cancelling is a choice, not an error: the screen stays as it was.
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
