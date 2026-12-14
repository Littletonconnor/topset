import DesignSystem
import Store
import SwiftUI

/// "Check your email": six boxes for the code. The sixth digit checks it, with
/// no button. iOS offers the code from Mail above the keyboard because the
/// field is a one-time-code field.
struct CodeScreen: View {
    let email: String
    let signIn: any SignInService
    let onVerified: () -> Void

    @State private var check: CodeCheck
    @State private var sentAt = Date.now
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(email: String, signIn: any SignInService, onVerified: @escaping () -> Void) {
        self.email = email
        self.signIn = signIn
        self.onVerified = onVerified
        _check = State(initialValue: CodeCheck(email: email, signIn: signIn, onVerified: onVerified))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                intro
                ZStack {
                    field
                    CodeBoxes(entry: check.entry, look: look, isFocused: focused)
                        .shake(on: check.shakes, enabled: !reduceMotion)
                }
                .contentShape(.rect)
                .onTapGesture { focused = true }
                status
            }
            .padding(.horizontal, Space.s6)
            .padding(.top, Space.s2)
        }
        .scrollDismissesKeyboard(.never)
        .background(Palette.bg)
        .navigationTitle("Check your email")
        .navigationBarTitleDisplayMode(.large)
        .sensoryFeedback(.error, trigger: check.shakes)
        .sensoryFeedback(.success, trigger: check.phase == .verified)
        .onAppear { focused = true }
        // Leaving the screen mid-check must not finish sign-in for an
        // address the person went back to change.
        .onDisappear { check.cancel() }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Enter the 6-digit code sent to \(Text(verbatim: email).foregroundStyle(Palette.ink).bold()).")
                .font(.topsetBody)
                .foregroundStyle(Palette.ink2)
            Button {
                dismiss()
            } label: {
                Text("Change email").frame(minHeight: HitTarget.min).contentShape(.rect)
            }
            .disabled(check.isBusy)
            .font(.topsetCallout)
            .foregroundStyle(Palette.accentText)
            if !signIn.sendsEmail {
                Text("Email isn't connected yet, so no code is sent. Enter any 6 digits.")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
        }
    }

    /// The real input, under the boxes. Nearly transparent rather than hidden,
    /// so it keeps focus, the keyboard and the Mail suggestion.
    private var field: some View {
        TextField("Code", text: Binding(get: { check.entry.digits }, set: { check.type($0) }))
            .keyboardType(.numberPad)
            .textContentType(.oneTimeCode)
            .focused($focused)
            .foregroundStyle(.clear)
            .tint(.clear)
            .frame(height: 62)
            .opacity(0.02)
            .disabled(check.isBusy)
            .accessibilityLabel("Code")
            .accessibilityValue("\(check.entry.digits.count) of \(CodeEntry.length) digits")
    }

    @ViewBuilder
    private var status: some View {
        switch check.phase {
        case .typing:
            HStack {
                OpenMailButton()
                Spacer()
                resend
            }
        case .checking, .verified:
            HStack(spacing: Space.s3) {
                StackLoader()
                Text("Signing you in…").font(.topsetCallout).foregroundStyle(Palette.ink2)
            }
            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            .accessibilityElement(children: .combine)
        case .failed(let error):
            VStack(alignment: .leading, spacing: Space.s3) {
                SignInProblem(error: error)
                resend
            }
        }
    }

    private var resend: some View {
        ResendCountdown(sentAt: sentAt) { Task { await sendAgain() } }
    }

    private var look: CodeBoxes.Look {
        switch check.phase {
        case .typing, .checking: .typing
        case .failed: .wrong
        case .verified: .accepted
        }
    }

    private func sendAgain() async {
        do {
            try await signIn.sendCode(to: email)
            sentAt = .now
            check.restart()
            focused = true
        } catch {
            check.fail(error)
        }
    }
}

#Preview {
    NavigationStack {
        CodeScreen(email: "dana@example.com", signIn: OnDeviceSignIn()) {}
    }
}
