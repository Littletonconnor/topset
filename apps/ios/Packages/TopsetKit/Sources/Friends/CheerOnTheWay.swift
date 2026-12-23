import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A walk or run under way, with friends: a line about the cheers waiting at
/// the first mile, with a tap as the lifter passes them. With none it takes
/// no space.
public struct CheerOnTheWay: View {
    private let metres: Double

    @Query private var states: [FriendsState]
    @Query private var finished: [Workout]

    /// - Parameter metres: how far this walk or run has gone.
    public init(metres: Double) {
        self.metres = metres
        var last = WorkoutQuery.completed()
        last.fetchLimit = 1
        _finished = Query(last)
    }

    public var body: some View {
        if let tab = states.first?.tab, let cheers = CheerWaiting(tab, last: finished.first?.id) {
            HStack(spacing: Space.s3) {
                FaceStack(people: cheers.faces, size: 32)
                Text(verbatim: cheers.line(after: metres)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Spacer(minLength: 0)
                Image(systemName: metres < CheerWaiting.flagAt ? "flag.fill" : "hands.clap.fill")
                    .foregroundStyle(Palette.accent)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, Space.s2)
            .accessibilityElement(children: .combine)
            .cue(trigger: metres >= CheerWaiting.flagAt) { _, passed in passed ? .success : nil }
        }
    }
}
