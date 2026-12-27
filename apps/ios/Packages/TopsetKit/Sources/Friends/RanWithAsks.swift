import Contracts
import DesignSystem
import Store
import SwiftUI

/// Friends asking whether the lifter ran with them, under Waiting on you on Friends.
struct RanWithAsks: View {
    let asks: [RanWithAskRecord]
    let colors: [String: PlateColor]
    let sync: SyncService

    var body: some View {
        // The first ask's Yes is the page's one solid blue button.
        ForEach(asks) { ask in
            RanWithAskCard(ask: ask, color: colors[ask.fromID], leads: ask.id == asks.first?.id, sync: sync)
        }
    }
}
