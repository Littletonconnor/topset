import Contracts
import DesignSystem
import Store
import SwiftUI

/// The email way in. One step for new and returning lifters: Topset emails a
/// code, and the same code creates the account or opens it.
struct EmailSignInScreen: View {
    let signIn: any SignInService
    let onCodeSent: (String) -> Void
    let onPasskey: (PasskeyAccount) -> Void

    @State private var sender: CodeSender
    @State private var email = ""
    @State private var sending = false
    @State private var problem: SignInError?
    @State private var hasOpened = false
    @State private var offering: Task<Void, Never>?
    @FocusState private var focused: Bool

    init(
        signIn: any SignInService, onCodeSent: @escaping (String) -> Void,
        onPasskey: @escaping (PasskeyAccount) -> Void
    ) {
        self.signIn = signIn
        self.onPasskey = onPasskey
        self.onCodeSent = onCodeSent
        _sender = State(initialValue: CodeSender(signIn: signIn))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                SceneCard(
                    "kettlebell-swing", title: Text("Sign in or create an account with a code."), size: .strip)
                VStack(alignment: .leading, spacing: Space.s2) {
                    field
                    Text("Topset emails the code. No password needed.")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .padding(.horizontal, Space.s1)
                }
                PersonCheck(sender: sender)
                if let problem {
                    SignInProblem(error: problem)
                        .motionTransition(.slide(.top))
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .motion(problem == nil ? .exit : .enter, value: problem)
        }
        .background(Palette.bg)
        .navigationTitle("Your email")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(problem == .offline ? "Try again" : "Send code") { Task { await send() } }
                .working(sending)
                .disabled(!SignInIdentity.isEmail(email))
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        // Only the first time: a keyboard that rises while the code page slides away covers Send code for good.
        .onAppear {
            focused = !hasOpened
            if !hasOpened { offering = Task { await offerPasskey() } }
            hasOpened = true
        }
        .onDisappear {
            offering?.cancel()
            sender.cancel()
        }
    }

    private var field: some View {
        HStack(spacing: Space.s3) {
            Image(systemName: "envelope")
                .foregroundStyle(Palette.ink3)
                .accessibilityHidden(true)
            TextField("you@example.com", text: $email)
                .font(.system(.title3, weight: .medium))
                .foregroundStyle(Palette.ink)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.send)
                .focused($focused)
                .onSubmit { Task { await send() } }
                .onChange(of: email) { problem = nil }
                .accessibilityLabel("Email")
            if !email.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") {
                    email = ""
                    focused = true
                }
                .labelStyle(.iconOnly)
                .foregroundStyle(Palette.ink3)
                .frame(minWidth: HitTarget.min, minHeight: HitTarget.min)
            }
        }
        .padding(.leading, Space.s4)
        .frame(minHeight: HitTarget.button)
        .cardSurface()
        .overlay {
            RoundedRectangle(cornerRadius: Radius.xl)
                .strokeBorder(focused ? Palette.accent : .clear, lineWidth: 2)
        }
        .shadow(color: focused ? Palette.accentRing : .clear, radius: 6)
    }

    /// Someone with a passkey is offered it before they type. Without one, nothing shows.
    private func offerPasskey() async {
        guard let challenge = await sender.passkeyChallenge(), email.isEmpty, !sending, !Task.isCancelled else {
            return
        }
        sending = true
        defer { sending = false }
        do throws(SignInError) {
            if let account = try await signIn.signIn(signing: challenge) { onPasskey(account) }
        } catch {
            problem = error
        }
    }

    private func send() async {
        guard SignInIdentity.isEmail(email), !sending else { return }
        offering?.cancel()
        let address = email.trimmingCharacters(in: .whitespaces).lowercased()
        sending = true
        defer { sending = false }
        do {
            try await sender.send(to: address)
            problem = nil
            onCodeSent(address)
        } catch {
            problem = error
            focused = false
        }
    }
}

#Preview {
    NavigationStack {
        EmailSignInScreen(signIn: OnDeviceSignIn(), onCodeSent: { _ in }, onPasskey: { _ in })
    }
}
