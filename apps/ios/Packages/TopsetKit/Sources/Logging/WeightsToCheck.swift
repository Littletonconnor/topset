import DesignSystem
import Store
import SwiftUI

/// On the summary while a weight still looks mistyped: each lift's question, with the same answers its set had.
struct WeightsToCheck: View {
    let sets: [WorkoutSet]
    let fix: () -> Void
    let confirm: (WorkoutSet) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Check the weight").padding(.horizontal, Space.s1)
            Card {
                VStack(alignment: .leading, spacing: Space.s3) {
                    ForEach(sets) { set in
                        if set.id != sets.first?.id { Divider() }
                        VStack(alignment: .leading, spacing: Space.s1) {
                            Text(verbatim: set.exercise?.name ?? "")
                                .font(.topsetHeadline).foregroundStyle(Palette.ink)
                            LoadCheck(set: set, fix: fix, confirm: { confirm(set) })
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
