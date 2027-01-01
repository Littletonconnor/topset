import DesignSystem
import Observation
import Store
import SwiftUI

/// What the code screen is doing with the digits: taking them, checking
/// them with sign-in, or done. Kept apart from the view so the rules are
/// tested: one check per code, and never a spinner with nothing behind it.
@MainActor
@Observable
final class CodeCheck {
    enum Phase: Equatable {
        case typing
        case checking
        case failed(SignInError)
        case verified
    }

    private(set) var entry: CodeEntry
    private(set) var phase = Phase.typing
    /// Counts wrong codes, for the boxes' shake and the error haptic.
    private(set) var shakes = 0
    /// The check in flight, if any.
    private(set) var pending: Task<Void, Never>?

    private let email: String
    private let signIn: any SignInService
    private let isLong: Bool
    private let pause: Duration
    private let onVerified: () -> Void

    /// - Parameters:
    ///   - isLong: codes have eight digits, not six.
    ///   - pause: how long the accepted boxes show before moving on.
    init(
        email: String, signIn: any SignInService, isLong: Bool = false, pause: Duration = .milliseconds(350),
        onVerified: @escaping () -> Void
    ) {
        self.email = email
        self.signIn = signIn
        self.isLong = isLong
        entry = CodeEntry(isLong: isLong)
        self.pause = pause
        self.onVerified = onVerified
    }

    /// True while a check runs or has passed; the field takes no input then.
    var isBusy: Bool { phase == .checking || phase == .verified }

    /// Takes what the field holds. The field reports the same text again while
    /// a code is checked (the Mail suggestion and redraws do), so input is
    /// ignored then, and the last digit starts exactly one check.
    func type(_ text: String) {
        guard !isBusy else { return }
        entry.update(text)
        if case .failed = phase { phase = .typing }
        guard entry.isComplete else { return }
        // Busy from this moment, not from when the task starts, so a second
        // report of the same digits can't start or cancel anything.
        phase = .checking
        pending = Task { await check() }
    }

    /// Stops a check, as leaving the screen does, and goes back to typing.
    func cancel() {
        pending?.cancel()
        pending = nil
        if phase == .checking { phase = .typing }
    }

    /// A new code was sent: empty boxes, ready to type.
    func restart() {
        entry = CodeEntry(isLong: isLong)
        phase = .typing
    }

    /// Sending a new code failed.
    func fail(_ error: SignInError) {
        phase = .failed(error)
    }

    private func check() async {
        do {
            try await signIn.verify(code: entry.digits, email: email)
            guard !Task.isCancelled else {
                phase = .typing
                return
            }
            Motion.animate(.layout) { phase = .verified }
            try? await Task.sleep(for: pause)
            guard !Task.isCancelled else { return }
            onVerified()
        } catch {
            // Never leave the spinner up: a cancelled check goes back to typing.
            guard !Task.isCancelled else {
                phase = .typing
                return
            }
            Motion.animate(.layout) { phase = .failed(error) }
            shakes += 1
        }
    }
}
