import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One of the three lifts Wilks counts, with its estimated max once it has one.
struct WilksLift: Identifiable, Equatable {
    let id: String
    let name: String
    let e1rmLb: Double?

    static func all(_ data: HomeData) -> [WilksLift] {
        Wilks.lifts.map { WilksLift(id: $0, name: WilksReading.name($0), e1rmLb: data.lifts[$0]?.e1rmLb) }
    }
}

/// The score, which way it is going, and the three lifts as loaded bars, on
/// the pinned card and at the top of its page. Before there is a score: what
/// it needs, with the lifts there are so far.
struct WilksCard: View {
    let reading: Result<WilksReading, WilksReading.Missing>
    let lifts: [WilksLift]
    let onLog: () -> Void
    let onScale: (Wilks.Scale) -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                switch reading {
                case .success(let wilks):
                    let verdict = WilksWidget.verdict(wilks)
                    PictureWords(
                        WidgetType.wilks.title, [.init(WilksWidget.whole(wilks.score))], detail: verdict?.words,
                        isUp: verdict?.tone == .up)
                case .failure(let missing): ask(missing)
                }
                VStack(spacing: Space.s2) {
                    ForEach(lifts) { WilksBar(lift: $0) }
                }
            }
        }
    }

    @ViewBuilder
    private func ask(_ missing: WilksReading.Missing) -> some View {
        switch missing {
        case .lifts(let names): PictureAsk(WilksWidget.liftsSentence(names))
        case .bodyweight:
            PictureAsk(
                String(localized: "Weigh in once to see your Wilks"), button: String(localized: "Log body weight"),
                action: onLog)
        case .scale:
            PictureAsk(String(localized: "Wilks has one scale for men and one for women"))
            ScaleMenu { onScale($0) }
        }
    }
}

/// A lift's estimated max over its name, beside the bar loaded with it.
private struct WilksBar: View {
    let lift: WilksLift

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s1))
            : AnyLayout(HStackLayout(spacing: Space.s2))
        layout {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: lift.e1rmLb.map { loadLabel($0, whole: true) } ?? String(localized: "To log"))
                    .font(.system(.subheadline, weight: .semibold)).monospacedDigit()
                    .foregroundStyle(lift.e1rmLb == nil ? Palette.ink2 : Palette.ink)
                Text(verbatim: lift.name).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .maxLines(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            FrontBar(
                plates: lift.e1rmLb.map { NearestPlates.side($0) }?.map {
                    WeightPlate($0, metric: WeightUnit.current == .kilograms)
                } ?? []
            )
            .frame(width: 220, height: 44)
        }
        .accessibilityElement(children: .combine)
    }
}
