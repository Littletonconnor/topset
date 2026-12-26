import DesignSystem
import Store
import SwiftUI
import Training

/// The trade before it starts: each muscle's new sets as plates on its bar,
/// and the muscles that hold on fewer.
struct BringUpTradeScreen: View {
    let trade: BringUpTrade
    let onStart: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                Text(verbatim: BringUpText.title(trade.muscles)).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.s2)
                VStack(spacing: Space.s3) {
                    ForEach(trade.gains, content: gain)
                }
                if trade.holds.isEmpty {
                    holding
                } else {
                    TitledSection("Holding steady") {
                        holds
                        holding
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(BringUpText.title(trade.muscles))
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Start next workout", action: onStart)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private func gain(_ gain: BringUpTrade.Gain) -> some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                if trade.gains.count > 1 {
                    Text(verbatim: gain.muscle.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                }
                SetSleeve(done: Int(gain.from), target: Int(gain.to.rounded(.up))).frame(height: 84)
                Text(
                    "\(Text(verbatim: BringUpText.sets(gain)).fontWeight(.semibold).foregroundStyle(Palette.ink)) Trained first, while you’re fresh."
                )
                .font(.topsetCallout)
                .foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var holds: some View {
        VStack(spacing: 0) {
            ForEach(trade.holds) { hold in
                if hold.id != trade.holds.first?.id { Divider().padding(.leading, PageRow.inset) }
                HStack(spacing: Space.s3) {
                    ExerciseIcon(hold.group.liftID, size: 36)
                    SideBySide {
                        Text(verbatim: PlanReview.name(hold.group)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    } trailing: {
                        SetsChange(from: hold.from, to: hold.to)
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    private var holding: some View {
        Text(verbatim: BringUpText.holding(trade)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Space.s1)
    }
}

/// "14 → 10": a muscle's sets a week before and after.
struct SetsChange: View {
    let from: Double
    let to: Double

    var body: some View {
        HStack(spacing: Space.s1) {
            Text(verbatim: "\(HouseText.sets(from)) →").foregroundStyle(Palette.ink2)
            Text(verbatim: HouseText.sets(to)).fontWeight(.semibold).foregroundStyle(Palette.ink)
        }
        .font(.topsetBody)
        .monospacedDigit()
        .accessibilityElement()
        .accessibilityLabel(Text("From \(HouseText.sets(from)) to \(HouseText.sets(to)) sets a week"))
    }
}
