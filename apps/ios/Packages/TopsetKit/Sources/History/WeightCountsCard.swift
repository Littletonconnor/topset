import DesignSystem
import SwiftUI
import Training

/// Your top weights: each of the lift's top weights with how many working
/// sets were done at it, the most reps, and when last. The heaviest is gold;
/// the bars are grey because nothing here taps.
struct WeightCountsCard: View {
    let weights: [LiftBests.Weight]

    var body: some View {
        let most = max(weights.map(\.sets).max() ?? 1, 1)
        let heaviest = weights.first?.loadLb
        VStack(spacing: 0) {
            ForEach(Array(weights.enumerated()), id: \.element.id) { index, weight in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                HStack(alignment: .center, spacing: Space.s3) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(verbatim: loadText(weight.loadLb)).numberStyle(.sm).foregroundStyle(Palette.ink)
                        Text(verbatim: WeightUnit.current.symbol).font(.topsetFootnote).foregroundStyle(Palette.ink3)
                    }
                    .frame(minWidth: 72, alignment: .leading)
                    VStack(alignment: .leading, spacing: Space.s1) {
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Palette.track)
                                Capsule().fill(weight.loadLb == heaviest ? Palette.record : Palette.ink3)
                                    .frame(width: max(8, proxy.size.width * Double(weight.sets) / Double(most)))
                            }
                        }
                        .frame(height: 8)
                        HStack {
                            Text(
                                verbatim:
                                    "\(weight.sets) \(weight.sets == 1 ? "time" : "times") · best × \(weight.bestReps)")
                            Spacer(minLength: Space.s2)
                            Text(verbatim: "last \(weight.last.formatted(.dateTime.month(.abbreviated).day()))")
                                .foregroundStyle(Palette.ink2)
                        }
                        .font(.topsetFootnote).foregroundStyle(Palette.ink)
                    }
                }
                .padding(.horizontal, Space.s4).padding(.vertical, Space.s3)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    Text(
                        verbatim:
                            "\(loadLabel(weight.loadLb)): \(weight.sets) sets, best \(weight.bestReps) reps, last \(weight.last.formatted(date: .abbreviated, time: .omitted))"
                    ))
            }
        }
        .cardSurface()
    }
}
