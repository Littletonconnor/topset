import DesignSystem
import SwiftUI

/// Under the rack: what earns a week its plate, on a program and without one.
struct WeekRules: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("How a week gets its plate")
            VStack(spacing: 0) {
                rule("calendar", "On a program", "Lift on as many days as it planned that week")
                Divider().padding(.leading, 60)
                rule("figure.strengthtraining.traditional", "Without one", "Train on your usual number of days")
            }
            .cardSurface()
        }
    }

    private func rule(_ symbol: String, _ who: LocalizedStringKey, _ what: LocalizedStringKey) -> some View {
        HStack(spacing: Space.s3) {
            Image(systemName: symbol).font(.topsetTitle3).foregroundStyle(Palette.ink2)
                .inFixedShape()
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(who).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(what).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }
}
