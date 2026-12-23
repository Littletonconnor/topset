import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The banner over the first set of a workout: who cheered the last one. The
/// live workout takes it away once a set is logged. With no cheers waiting it
/// takes no space.
public struct CheerGreeting: View {
    @Query private var states: [FriendsState]
    @Query private var finished: [Workout]

    public init() {
        var last = WorkoutQuery.completed()
        last.fetchLimit = 1
        _finished = Query(last)
    }

    public var body: some View {
        if let tab = states.first?.tab, let cheers = CheerWaiting(tab, last: finished.first?.id) {
            HStack(spacing: Space.s3) {
                FaceStack(people: cheers.faces, size: 40, ring: Palette.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: cheers.title).font(.topsetHeadline)
                    Text(verbatim: cheers.detail).font(.topsetFootnote)
                }
                Spacer(minLength: Space.s2)
                Image(systemName: "hands.clap").font(.topsetTitle3).accessibilityHidden(true)
            }
            .foregroundStyle(Palette.onAccent)
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .background(Palette.accent, in: .rect(cornerRadius: Radius.xl))
            .padding(.horizontal, Space.s4)
            .accessibilityElement(children: .combine)
            .cueOnAppear(.lightTap)
        }
    }
}
