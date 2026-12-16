import DesignSystem
import Foundation
import Store
import SwiftUI

/// Today's card in a block's last week: the next block is ready, how many
/// changes Topset suggests from how this one went, and one button to look
/// them over. It leaves once the lifter answers or the block ends.
struct BlockCheckInCard: View {
    let checkIn: BlockCheckIn
    let now: Date
    let open: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: checkIn.headline).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: checkIn.detail(now: now)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                CardButton("Look it over", .tinted, action: open)
            }
        }
    }
}

#Preview {
    BlockCheckInCard(
        checkIn: BlockCheckIn(
            programID: "prg_1", block: 2, weeks: 6, lighterLastWeek: true,
            endsOn: .now.addingTimeInterval(3 * 86_400), startsOn: .now.addingTimeInterval(4 * 86_400)),
        now: .now, open: {}
    )
    .padding()
    .background(Palette.bg)
}
