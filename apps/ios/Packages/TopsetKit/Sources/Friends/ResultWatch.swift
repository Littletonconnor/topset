import Contracts
import Store
import SwiftData
import SwiftUI

/// Hands over the result of a challenge somebody just won, once, as the lifter comes into the app: at once when the
/// phone has it, or when the read that starts then brings it. Later it waits on Today instead, so nothing
/// opens over what the lifter is doing. It draws nothing.
public struct ResultWatch: View {
    private let cameIn: Date
    private let onResult: (String) -> Void

    @Query private var states: [FriendsState]

    /// How long after coming in a result still opens by itself.
    static let window: TimeInterval = 15

    private struct Moment: Equatable {
        let cameIn: Date
        let version: Int?
    }

    /// - Parameters:
    ///   - cameIn: when the app last came on screen.
    ///   - onResult: opens the result with this id.
    public init(cameIn: Date, onResult: @escaping (String) -> Void) {
        self.cameIn = cameIn
        self.onResult = onResult
    }

    public var body: some View {
        Color.clear
            .accessibilityHidden(true)
            .task(id: Moment(cameIn: cameIn, version: states.first?.version)) {
                guard Self.isOpen(since: cameIn) else { return }
                // Whatever opens with the app, such as the workout left running or a tapped link, goes first.
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled, let state = states.first,
                    let id = Self.result(in: state, today: LocalDate.string(for: .now))
                else { return }
                onResult(id)
            }
    }

    static func isOpen(since cameIn: Date, now: Date = .now) -> Bool { now.timeIntervalSince(cameIn) < window }

    /// The newest result not seen that somebody won.
    static func result(in state: FriendsState, today: String) -> String? {
        FriendsHome.unseen(state.challenges, seen: state.seenResults, today: today)
            .flatMap { result in result.members.contains { $0.outcome == .won } ? result.id : nil }
    }
}
