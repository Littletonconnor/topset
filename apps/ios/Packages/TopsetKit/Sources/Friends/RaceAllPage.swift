import DesignSystem
import SwiftUI

/// Every kind of challenge, off New challenge, in the same sections. Whoever was
/// picked there is still in it.
struct RaceAllPage: View {
    let picks: RacePicks
    let sides: [Race.Side]
    let onOpen: (Race.Kind) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: Space.s5) {
                ForEach(RaceGroup.allCases, id: \.self) { group in
                    RaceTiles(group: group, kinds: picks.all(group), sides: sides, line: RaceText.hint, onOpen: onOpen)
                }
            }
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .scrollEdgeEffectStyle(.hard, for: .top)
        .navigationTitle("All challenges")
        .navigationBarTitleDisplayMode(.inline)
    }
}
