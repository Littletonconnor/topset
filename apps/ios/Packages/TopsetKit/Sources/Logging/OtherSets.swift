import DesignSystem
import Store
import SwiftUI
import Training

/// Every set but the one you're on, in order under its card, a line each.
/// Warm-ups fold to one line once they're all logged, so the working sets
/// stay in sight; a tap on it shows each one again.
struct OtherSets<Line: View>: View {
    /// All the sets the page shows, in the order they're done.
    let sets: [WorkoutSet]
    /// The set in the card.
    let open: WorkoutSet?
    @ViewBuilder let line: (WorkoutSet) -> Line

    @State private var showsWarmUps = false

    var body: some View {
        let folded = !showsWarmUps && OtherSetsFold.folds(sets, open: open)
        VStack(alignment: .leading, spacing: Space.s1) {
            if folded { warmUps }
            ForEach(sets) { set in
                if set.id != open?.id, !(folded && set.type == .warmup) { line(set) }
            }
        }
        .motion(.layout, value: folded)
    }

    private var warmUps: some View {
        Button {
            showsWarmUps = true
        } label: {
            HStack(spacing: Space.s3) {
                SetBadge(label: "W")
                Text("Warm-up").foregroundStyle(Palette.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "checkmark").font(.body.weight(.bold)).foregroundStyle(Palette.accentText)
                    .frame(width: HitTarget.min, height: HitTarget.min)
            }
            .font(.topsetBody.weight(.medium))
            .padding(.leading, Space.s1)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Warm-up sets, logged"))
        .accessibilityHint(Text("Shows each set"))
        .accessibilityAddTraits(.isButton)
    }
}

/// When the warm-ups fold: there are two or more, all are logged, none is
/// open in the card, and none has a weight still to confirm.
enum OtherSetsFold {
    static func folds(_ sets: [WorkoutSet], open: WorkoutSet?) -> Bool {
        let warmUps = sets.filter { $0.type == .warmup }
        return warmUps.count > 1
            && warmUps.allSatisfy { $0.isLogged && !$0.loadInDoubt && $0.id != open?.id }
    }
}
