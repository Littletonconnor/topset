import AuthenticationServices
import DesignSystem
import SwiftUI

/// The first screen: what Topset is, in three lines, and the two ways in.
/// Sign in with Apple is the main path; email is the fallback for people
/// without an Apple Account they want to use.
struct WelcomeScreen: View {
    let onSignedIn: (SignInIdentity) -> Void
    let onEmail: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            Spacer(minLength: Space.s8)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(verbatim: "topset")
                    .font(.system(size: 44, weight: .heavy))
                    .tracking(-1.2)
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("The fastest way to log a lift. The cleanest record for your AI.")
                    .font(.topsetTitle2)
                    .foregroundStyle(Palette.ink)
            }
            VStack(alignment: .leading, spacing: Space.s5) {
                feature("One tap per set", "Last time is pre-filled. Works offline.", symbol: "checkmark")
                feature(
                    "Your AI, connected",
                    "Claude, ChatGPT or any MCP app reads your training and drafts programs.",
                    symbol: "sparkles"
                )
                feature("Nothing changes without you", "Every AI change is a draft you approve.", symbol: "hand.raised")
            }
            Spacer()
            signIn
        }
        .padding(.horizontal, Space.s6)
        .padding(.bottom, Space.s4)
        .background(Palette.bg)
        .toolbarVisibility(.hidden, for: .navigationBar)
    }

    private func feature(_ title: LocalizedStringKey, _ detail: LocalizedStringKey, symbol: String) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            Image(systemName: symbol)
                .font(.topsetHeadline)
                .foregroundStyle(Palette.accentText)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(detail).font(.topsetCallout).foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var signIn: some View {
        VStack(spacing: Space.s3) {
            if let problem {
                Text(problem)
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            SignInWithAppleButton(.signIn, onRequest: request, onCompletion: complete)
                .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                .frame(height: HitTarget.primary)
                .clipShape(.rect(cornerRadius: Radius.xl))
            SecondaryButton("Continue with email", systemImage: "envelope", action: onEmail)
            Text("By continuing you agree to the Terms and Privacy Policy.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink3)
                .multilineTextAlignment(.center)
        }
    }

    private func request(_ request: ASAuthorizationAppleIDRequest) {
        request.requestedScopes = [.fullName, .email]
    }

    private func complete(_ result: Result<ASAuthorization, any Error>) {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else { return }
            problem = nil
            onSignedIn(
                SignInIdentity(
                    name: SignInIdentity.name(from: credential.fullName),
                    email: credential.email,
                    appleUserID: credential.user
                )
            )
        case .failure(let error as ASAuthorizationError) where error.code == .canceled:
            problem = nil
        case .failure:
            problem = String(localized: "Sign in with Apple didn't work this time. Continue with email instead.")
        }
    }
}

#Preview {
    NavigationStack {
        WelcomeScreen(onSignedIn: { _ in }, onEmail: {})
    }
}
