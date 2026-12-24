import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The banner over the first set of a workout: who cheered since the last one. The
/// live workout takes it away once a set is logged. With no cheers waiting it
/// takes no space.
public struct CheerGreeting: View {
    @Query private var states: [FriendsState]
    @Environment(\.modelContext) private var context
    @State private var cheers: CheerWaiting?

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            if let cheers { banner(cheers) }
        }
        .onChange(of: states.first?.version, initial: true) {
            cheers = states.first.flatMap { CheerWaiting($0.tab, since: CheerWaiting.since(in: context)) }
        }
    }

    private func banner(_ cheers: CheerWaiting) -> some View {
        HStack(spacing: Space.s3) {
            FaceStack(
                people: cheers.faces, size: 40, ring: Palette.onAccent,
                colors: FriendsWeek.colors(states.first?.tab.people ?? []))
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
