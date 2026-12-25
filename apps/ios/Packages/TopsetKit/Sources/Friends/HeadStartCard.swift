import Contracts
import DesignSystem
import SwiftUI

/// The switch that starts whoever covers less in a usual week further along
/// the trail, with how far that is under it.
struct HeadStartCard: View {
    @Binding var isOn: Bool
    /// Everyone in it.
    let people: [FriendRecord]
    /// How many days it runs.
    let days: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Toggle("Head start", isOn: $isOn)
                .font(.topsetBody)
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, Space.s4)
                .frame(minHeight: 52)
                .cardSurface()
            Text(verbatim: RaceText.headStart(people, days: days))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .padding(.horizontal, Space.s1)
        }
    }
}
