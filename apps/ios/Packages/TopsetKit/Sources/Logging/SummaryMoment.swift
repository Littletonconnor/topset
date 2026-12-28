import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The workout's one big moment, first on Workout complete, as a picture of
/// what was done. A new best leads, on the bar it was lifted on, loaded with
/// its own plates and bent by them; then a lifetime milestone, cast on a plate;
/// then the biggest gain on last time, with the lifter doing that lift. With
/// none of them there is no card, and the week leads the page on its own. At
/// the largest text sizes a medal takes the picture's place.
struct SummaryMoment: View {
    let moment: WorkoutSummaryText.Moment

    @State private var shown = false
    @State private var gym: GymInput?
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            plain
        } else {
            switch moment.picture {
            case .bar(let id, let loadLb): best(id, loadLb: loadLb)
            case .lift(let id): SceneCard(id, title: title, detail: detail)
            case .plate(let count): SceneCard(cast: count, title: title, detail: detail)
            case nil: plain
            }
        }
    }

    private var title: Text { Text(verbatim: moment.title) }
    private var detail: Text { Text(verbatim: moment.lines.joined(separator: "\n")) }

    private func best(_ exerciseID: String, loadLb: Double?) -> some View {
        Group {
            if let plates = plates(exerciseID, loadLb: loadLb) {
                let light = TrailLight(at: .now)
                VStack(spacing: 2) {
                    title.font(.topsetTitle2)
                    detail.font(.topsetFootnote.weight(.medium))
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .onSky(light)
                .padding([.horizontal, .top], Space.s4)
                .padding(.bottom, BentBar.room)
                .frame(maxWidth: .infinity)
                .background { BentBar(plates: plates, light: light) }
                .clipShape(.rect(cornerRadius: Radius.xl))
            } else {
                SceneCard(exerciseID, title: title, detail: detail)
            }
        }
        .accessibilityElement(children: .combine)
        .onAppear { gym = gym ?? WorkoutLog(context: context).gym }
    }

    /// Each side's plates, for a lift on a straight bar.
    private func plates(_ exerciseID: String, loadLb: Double?) -> [WeightPlate]? {
        guard let gym, case .bar(let plates) = LiftLoad.forSet(Catalog.exercise(exerciseID), loadLb: loadLb, gym: gym)
        else { return nil }
        return plates.map { WeightPlate($0, metric: WeightUnit.current == .kilograms) }
    }

    private var plain: some View {
        Card {
            VStack(spacing: Space.s2) {
                medal(moment.kind)
                    .scaleEffect(shown ? 1 : 0.6)
                    .opacity(shown ? 1 : 0)
                    .motion(.enter, value: shown)
                    .padding(.bottom, Space.s1)
                Text(verbatim: moment.title)
                    .font(.topsetTitle2)
                    .foregroundStyle(Palette.ink)
                ForEach(moment.lines, id: \.self) { line in
                    Text(verbatim: line)
                        .font(.topsetBody)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .combine)
        .onAppear { shown = true }
    }

    private func medal(_ kind: WorkoutSummaryText.Moment.Kind) -> some View {
        let symbol: String
        let tint: Color
        switch kind {
        case .best:
            symbol = "star.fill"
            tint = Palette.recordShape
        case .gain:
            symbol = "arrow.up"
            tint = Palette.statusUp
        case .milestone:
            symbol = "medal"
            tint = Palette.ink
        }
        return Image(systemName: symbol)
            .font(.topsetSymbolEmpty.weight(.semibold))
            .foregroundStyle(tint)
            .frame(width: 76, height: 76).inFixedShape()
            .background(kind == .milestone ? Palette.track : tint.opacity(0.16), in: .circle)
            .accessibilityHidden(true)
    }
}
