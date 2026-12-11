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

    private enum Phase: Equatable {
        case typing
        case checking
        case failed(SignInError)
        case verified
    }

    @State private var entry = CodeEntry()
    @State private var phase = Phase.typing
    @State private var sentAt = Date.now
    @State private var shakes = 0
    @State private var pending: Task<Void, Never>?
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                intro
                ZStack {
                    field
                    CodeBoxes(entry: entry, look: look, isFocused: focused)
                        .shake(on: shakes, enabled: !reduceMotion)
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
        .sensoryFeedback(.error, trigger: shakes)
        .sensoryFeedback(.success, trigger: phase == .verified)
        .onAppear { focused = true }
        // Leaving the screen mid-check must not finish sign-in for an
        // address the person went back to change.
        .onDisappear { pending?.cancel() }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Enter the code we sent to \(Text(verbatim: email).foregroundStyle(Palette.ink).bold()).")
                .font(.topsetBody)
                .foregroundStyle(Palette.ink2)
            Button("Change email") { dismiss() }
                .disabled(phase == .checking || phase == .verified)
                .font(.topsetCallout)
                .foregroundStyle(Palette.accentText)
                .frame(minHeight: HitTarget.min)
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
        TextField("Code", text: Binding(get: { entry.digits }, set: { type($0) }))
            .keyboardType(.numberPad)
            .textContentType(.oneTimeCode)
            .focused($focused)
            .foregroundStyle(.clear)
            .tint(.clear)
            .frame(height: 62)
            .opacity(0.02)
            .disabled(phase == .checking || phase == .verified)
            .accessibilityLabel("Code")
            .accessibilityValue("\(entry.digits.count) of \(CodeEntry.length) digits")
    }

    @ViewBuilder
    private var status: some View {
        switch phase {
        case .typing:
            HStack {
                Button {
                    if let mail = URL(string: "message:") { openURL(mail) }
                } label: {
                    Label("Open Mail", systemImage: "envelope")
                        .font(.topsetCallout)
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, Space.s4)
                        .frame(minHeight: HitTarget.min)
                        .background(Palette.fillControl, in: .capsule)
                }
                .buttonStyle(.plain)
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

    /// Counts down to the next allowed code, then becomes the button.
    private var resend: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let left = ResendClock.secondsLeft(sentAt: sentAt, now: context.date)
            if left > 0 {
                Text("New code in \(ResendClock.label(left))")
                    .font(.topsetCallout)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .frame(minHeight: HitTarget.min)
            } else {
                Button("Send a new code") { Task { await sendAgain() } }
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.accentText)
                    .frame(minHeight: HitTarget.min)
            }
        }
    }

    private var look: CodeBoxes.Look {
        switch phase {
        case .typing, .checking: .typing
        case .failed: .wrong
        case .verified: .accepted
        }
    }

    private func type(_ text: String) {
        entry.update(text)
        if case .failed = phase { phase = .typing }
        if entry.isComplete {
            pending?.cancel()
            pending = Task { await check() }
        }
    }

    private func check() async {
        guard phase == .typing else { return }
        phase = .checking
        do {
            try await signIn.verify(code: entry.digits, email: email)
            guard !Task.isCancelled else { return }
            withAnimation(.snappy) { phase = .verified }
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            onVerified()
        } catch {
            guard !Task.isCancelled else { return }
            withAnimation(.snappy) { phase = .failed(error) }
            shakes += 1
        }
    }

    private func sendAgain() async {
        do {
            try await signIn.sendCode(to: email)
            sentAt = .now
            entry = CodeEntry()
            phase = .typing
            focused = true
        } catch {
            phase = .failed(error)
        }
    }
}

#Preview {
    NavigationStack {
        CodeScreen(email: "dana@example.com", signIn: OnDeviceSignIn()) {}
    }
}
