import DesignSystem
import SwiftUI
import Training

/// Today's readiness from Apple Health: the band's word and score, and what
/// moved it. Context for the session, never an order.
struct ReadinessCard: View {
    let result: ReadinessResult

    var body: some View {
        let text = ReadinessText(result)
        Card {
            HStack(alignment: .center, spacing: Space.s3) {
                Circle().fill(colour).frame(width: 10, height: 10).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    SectionLabel("Readiness")
                    Text(verbatim: text.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: text.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: Space.s2)
                if let score = result.score {
                    Text(verbatim: String(Int(score))).numberStyle(.lg).foregroundStyle(Palette.ink)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var colour: Color {
        switch result.band {
        case .green: Palette.ready
        case .yellow: Palette.caution
        case .red: Palette.alert
        case .none: Palette.ink3
        }
    }
}
