import Contracts
import DesignSystem
import Store
import SwiftUI

/// Friends asking whether the lifter ran with them, at the top of Friends. Nothing shows when none wait.
struct RanWithAsksSection: View {
    let asks: [RanWithAskRecord]
    let colors: [String: PlateColor]
    let sync: SyncService

    var body: some View {
        if !asks.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Ran with you")
                // The first ask's Yes is the page's one solid blue button.
                ForEach(asks) { ask in
                    RanWithAskCard(ask: ask, color: colors[ask.fromID], leads: ask.id == asks.first?.id, sync: sync)
                }
            }
        }
    }
}
