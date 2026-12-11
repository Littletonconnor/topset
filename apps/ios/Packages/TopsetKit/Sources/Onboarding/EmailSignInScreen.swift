import DesignSystem
import SwiftUI

/// The email fallback. Until accounts arrive with sync, the address is kept
/// on the phone to name the account later; nothing is sent yet.
struct EmailSignInScreen: View {
    let onContinue: (SignInIdentity) -> Void

    @State private var email = ""
    @FocusState private var focused: Bool

    var body: some View {
        Form {
            Section {
                TextField("you@example.com", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.continue)
                    .focused($focused)
                    .onSubmit(submit)
            } header: {
                Text("Email")
            } footer: {
                Text("Your workouts stay on this phone until sync arrives. This email names your account then.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Continue with email")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Continue", action: submit)
                .disabled(!SignInIdentity.isEmail(email))
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .onAppear { focused = true }
    }

    private func submit() {
        guard SignInIdentity.isEmail(email) else { return }
        onContinue(SignInIdentity(name: "", email: email.trimmingCharacters(in: .whitespaces).lowercased()))
    }
}

#Preview {
    NavigationStack {
        EmailSignInScreen { _ in }
    }
}
