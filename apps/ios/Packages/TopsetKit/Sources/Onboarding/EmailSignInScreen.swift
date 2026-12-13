import DesignSystem
import Store
import SwiftUI

/// The email way in. One step for new and returning lifters: Topset emails a
/// 6-digit code, and the same code creates the account or opens it.
struct EmailSignInScreen: View {
    let signIn: any SignInService
    let onCodeSent: (String) -> Void

    @State private var email = ""
    @State private var sending = false
    @State private var problem: SignInError?
    @FocusState private var focused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                Text("You'll get a 6-digit code by email to sign in.")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink2)
                VStack(alignment: .leading, spacing: Space.s2) {
                    field
                    Text("New or returning, it's the same step. No password, ever.")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .padding(.horizontal, Space.s1)
                }
                if let problem {
                    SignInProblem(error: problem)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .animation(.snappy, value: problem)
        }
        .background(Palette.bg)
        .navigationTitle("Your email")
        .navigationBarTitleDisplayMode(.large)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(problem == .offline ? "Try again" : "Send code") { Task { await send() } }
                .working(sending)
                .disabled(!SignInIdentity.isEmail(email))
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .onAppear { focused = true }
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
                Button("Clear", systemImage: "xmark.circle.fill") { email = "" }
                    .labelStyle(.iconOnly)
                    .foregroundStyle(Palette.ink3)
                    .frame(minWidth: HitTarget.min, minHeight: HitTarget.min)
            }
        }
        .padding(.leading, Space.s4)
        .frame(minHeight: HitTarget.gym)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.lg)
                .strokeBorder(focused ? Palette.accent : .clear, lineWidth: 2)
        }
        .shadow(color: focused ? Palette.accentRing : .clear, radius: 6)
    }

    private func send() async {
        guard SignInIdentity.isEmail(email), !sending else { return }
        let address = email.trimmingCharacters(in: .whitespaces).lowercased()
        sending = true
        defer { sending = false }
        do {
            try await signIn.sendCode(to: address)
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
        EmailSignInScreen(signIn: OnDeviceSignIn()) { _ in }
    }
}
