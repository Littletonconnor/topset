import DesignSystem
import Store
import SwiftUI

/// Next time: every weight that moves, up then down, then the lift that
/// repeats its own, or one row that shows them all when there are more. That row starts open over the first few
/// workouts and when nothing moves, so the section always names a weight.
/// Each lift opens its sheet.
struct NextTimeSection: View {
    let next: WorkoutSummaryText.NextTimes
    let open: (WorkoutResult.NextTime) -> Void

    /// Where the guide scrolls Workout complete to.
    static let practiceID = "next-time"

    @State private var showingSame: Bool

    /// `isNewHere`: one of the lifter's first workouts, so every lift's weight is shown.
    init(
        next: WorkoutSummaryText.NextTimes, isNewHere: Bool = false,
        open: @escaping (WorkoutResult.NextTime) -> Void
    ) {
        self.next = next
        self.open = open
        _showingSame = State(initialValue: isNewHere || next.moving.isEmpty)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            InfoHeader("Next time", topic: .progression).padding(.horizontal, Space.s1)
            Card {
                VStack(alignment: .leading, spacing: Space.s3) {
                    if let note = next.note {
                        Text(verbatim: note).font(.topsetBody).foregroundStyle(Palette.ink2)
                        Divider()
                    }
                    ForEach(next.moving) { lift in
                        if lift.id != next.moving.first?.id { Divider() }
                        liftButton(lift)
                    }
                    if !next.same.isEmpty {
                        if !next.moving.isEmpty { Divider() }
                        if next.foldsSame { sameToggle(count: next.same.count) }
                        if !next.foldsSame, let lift = next.same.first {
                            liftButton(lift)
                        } else if showingSame {
                            ForEach(next.same) { lift in
                                Divider()
                                liftButton(lift)
                            }
                        }
                    }
                }
            }
        }
    }

    private func sameToggle(count: Int) -> some View {
        Button {
            Motion.animate(.layout) { showingSame.toggle() }
        } label: {
            HStack {
                Text(verbatim: WorkoutSummaryText.sameLabel(count))
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.down")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.ink3)
                    .rotationEffect(.degrees(showingSame ? 180 : 0))
                    .frame(width: 20, height: 20).inFixedShape()
                    .accessibilityHidden(true)
            }
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(showingSame ? "Shown" : "Hidden"))
    }

    private func liftButton(_ lift: WorkoutResult.NextTime) -> some View {
        Button {
            open(lift)
        } label: {
            NextLiftRow(next: lift)
        }
        .buttonStyle(.plain)
        .modifier(FirstRing(isFirst: lift.id == (next.moving.first ?? next.same.first)?.id))
    }
}

/// The guide points at the first weight that moves.
private struct FirstRing: ViewModifier {
    let isFirst: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if isFirst {
            content.practiceRing(.nextTime, in: .rect(cornerRadius: Radius.sm))
        } else {
            content
        }
    }
}
