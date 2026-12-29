import Contracts
import DesignSystem
import Store
import SwiftUI

/// Yearly and monthly side by side, the chosen one ringed in blue.
struct PlanCards: View {
    let prices: [PlanPrice]
    @Binding var chosen: MembershipRecord.Plan

    var body: some View {
        SideBySide {
            card(.yearly)
        } trailing: {
            card(.monthly)
        }
        .cue(.selection, trigger: chosen)
    }

    @ViewBuilder
    private func card(_ plan: MembershipRecord.Plan) -> some View {
        if let price = prices.first(where: { $0.plan == plan }) {
            PlanCard(price: price, isChosen: plan == chosen) { chosen = plan }
        }
    }
}

private struct PlanCard: View {
    let price: PlanPrice
    let isChosen: Bool
    let onChoose: () -> Void

    var body: some View {
        Button(action: onChoose) {
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack {
                    Text(verbatim: PlanText.name(price.plan)).font(.topsetHeadline)
                    Spacer(minLength: 0)
                    Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(isChosen ? Palette.accent : Palette.ink3)
                }
                Text(verbatim: price.price).font(.topsetTitle1)
                Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .foregroundStyle(Palette.ink)
            .padding(Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
            .overlay {
                if isChosen { RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.accent, lineWidth: 3) }
            }
            .contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }

    private var detail: String {
        guard price.plan == .yearly else { return String(localized: "a month") }
        return price.perMonth.map { String(localized: "a year, \($0) a month") } ?? String(localized: "a year")
    }
}

/// "Have a code?", under the prices: a friend's free months or a creator's discount.
struct CodeRow: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s3) {
                Image(systemName: "tag").foregroundStyle(Palette.accentText)
                Text("Have a code?").foregroundStyle(Palette.ink)
                Spacer(minLength: 0)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.button)
            .cardSurface()
            .contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
    }
}
