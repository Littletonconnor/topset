import DesignSystem
import Store
import SwiftUI

/// Next time: the lifts going up, then one row that shows the lifts
/// repeating their weight. Each lift opens its sheet.
struct NextTimeSection: View {
    /// The lifts whose weight goes up.
    let up: [WorkoutResult.NextTime]
    /// The lifts repeating their weight.
    let same: [WorkoutResult.NextTime]
    let open: (WorkoutResult.NextTime) -> Void

    @State private var showingSame = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            InfoHeader("Next time", topic: .progression).padding(.horizontal, Space.s1)
            Card {
                VStack(spacing: Space.s3) {
                    ForEach(up) { next in
                        if next.id != up.first?.id { Divider() }
                        liftButton(next)
                    }
                    if !same.isEmpty {
                        if !up.isEmpty { Divider() }
                        sameToggle(count: same.count)
                        if showingSame {
                            ForEach(same) { next in
                                Divider()
                                liftButton(next)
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
                    .frame(width: 20, height: 20)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(showingSame ? "Shown" : "Hidden"))
    }

    private func liftButton(_ next: WorkoutResult.NextTime) -> some View {
        Button {
            open(next)
        } label: {
            NextLiftRow(next: next)
        }
        .buttonStyle(.plain)
    }
}
