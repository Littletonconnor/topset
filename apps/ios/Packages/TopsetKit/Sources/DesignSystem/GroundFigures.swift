import SwiftUI

/// What stands behind a page's one big line, in columns on its ground: what each lift gained, or the days a change
/// lands on with a plate for every set.
public struct GroundFigures: View {
    public struct Figure: Identifiable, Equatable, Sendable {
        /// Sets now and before, a gold plate for each one more.
        public struct Sets: Equatable, Sendable {
            let now: Int
            let before: Int

            public init(now: Int, before: Int) {
                self.now = now
                self.before = before
            }
        }

        public let id: String
        /// "+5 lb".
        let gain: String?
        let title: String
        let detail: String?
        let sets: Sets?

        public init(id: String, gain: String? = nil, title: String, detail: String?, sets: Sets? = nil) {
            self.id = id
            self.gain = gain
            self.title = title
            self.detail = detail
            self.sets = sets
        }
    }

    private let figures: [Figure]
    private let light: TrailLight

    @Environment(\.dynamicTypeSize) private var typeSize

    /// More than this leave no room for a lift's name.
    public nonisolated static let most = 3

    public init(_ figures: [Figure], light: TrailLight) {
        self.figures = Array(figures.prefix(Self.most))
        self.light = light
    }

    public var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Space.s4)) : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        layout {
            ForEach(figures) { figure in
                VStack(spacing: 2) {
                    if let sets = figure.sets { SetPlates(sets: sets).padding(.bottom, Space.s2) }
                    if let gain = figure.gain {
                        Text(verbatim: gain).font(.topsetTitle1).foregroundStyle(TrailLight.gold)
                    }
                    Text(verbatim: figure.title).font(.topsetHeadline).foregroundStyle(.white)
                    if let detail = figure.detail {
                        Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(light.groundInk)
                    }
                }
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .padding(.horizontal, Space.s1)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, WorkoutFloorShape.margin)
    }
}

/// A day's sets on a sleeve, the ones added in gold.
private struct SetPlates: View {
    let sets: GroundFigures.Figure.Sets

    private static let plate = CGSize(width: 9, height: 26)
    private static let gap: CGFloat = 3
    private static let sleeve: CGFloat = 6

    var body: some View {
        let count = max(sets.now, 1)
        Canvas { context, size in
            let bar = CGRect(x: 0, y: size.height / 2 - 1, width: size.width, height: 2)
            context.fill(Path(roundedRect: bar, cornerRadius: 1), with: .color(TrailLight.night.steel.bright))
            for place in 0..<count {
                var placed = context
                let step = Self.plate.width + Self.gap
                placed.translateBy(x: Self.sleeve + step * CGFloat(place) + Self.plate.width / 2, y: size.height / 2)
                let color = place < sets.before ? TrailLight.setBlue : TrailLight.gold
                PlateSlab(width: Self.plate.width, height: Self.plate.height, inks: .init(color)).paint(in: placed)
            }
        }
        .frame(
            width: Self.sleeve * 2 + CGFloat(count) * (Self.plate.width + Self.gap) - Self.gap,
            height: Self.plate.height
        )
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: Space.s6) {
        GroundFigures(
            [
                .init(id: "a", gain: "+2 reps", title: "Back Squat", detail: "255 × 5"),
                .init(id: "b", gain: "+1 rep", title: "Barbell Row", detail: "170 × 8"),
            ], light: .day)
        GroundFigures(
            [.init(id: "a", title: "Tuesday", detail: "4 sets, was 3", sets: .init(now: 4, before: 3))], light: .day)
    }
    .padding(.vertical, Space.s6)
    .background(TrailLight.day.ground)
}
