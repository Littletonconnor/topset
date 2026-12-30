import Foundation
import Store

/// When crash reporting starts: after the launch, or first of all when the launch before this one never got that far.
/// So opening the app never waits for it, and an app that crashes as it opens is still reported the next time it does.
@MainActor
final class ReportingStart {
    /// Set once a launch has lasted long enough to report on. Never having been set counts as a launch cut short, so
    /// the first one of all reports from its first line.
    static let finishedKey = "launch.finished"

    /// Long enough for Today to be drawn and still.
    private static let wait = Duration.seconds(2)

    private let defaults: UserDefaults
    private var begin: (() -> Void)?

    init(defaults: UserDefaults = .standard, begin: @escaping () -> Void) {
        self.defaults = defaults
        self.begin = begin
    }

    /// Called at the app's first line.
    func launch() {
        let isSteady = defaults.bool(forKey: Self.finishedKey)
        defaults.set(false, forKey: Self.finishedKey)
        if !isSteady { report() }
        Task {
            try? await Task.sleep(for: Self.wait)
            launched()
        }
    }

    /// The launch is over.
    func launched() {
        defaults.set(true, forKey: Self.finishedKey)
        report()
    }

    private func report() {
        begin?()
        begin = nil
    }
}
