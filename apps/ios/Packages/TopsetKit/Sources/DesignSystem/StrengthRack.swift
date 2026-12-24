import SwiftUI

/// A lift's levels as bars on a rack, each loaded with the weight it takes:
/// the lifter's own blue, with the plate in the sky behind it, the ones they
/// have passed dark and the ones ahead faint. Everyone stands on their level.
public struct StrengthRack<Face: View>: View {
    private let bars: [RackBar]
    private let mine: Int?
    private let people: [LevelStander]
    private let light: TrailLight
    private let top: CGFloat
    private let settled: Bool
    private let spoken: (Int) -> String
    private let onTap: (Int) -> Void
    private let face: (String, CGFloat) -> Face
    @State private var risen = false

    /// - Parameters:
    ///   - bars: the levels, the lowest first.
    ///   - mine: the lifter's own level; nil while nobody knows it.
    ///   - people: who stands on which level, in the order their faces go.
    ///   - top: the height at the top that words need.
    ///   - settled: draws the plate already up, for a still picture.
    ///   - spoken: the names of everyone on a level, for VoiceOver.
    ///   - onTap: opens who is on a level.
    ///   - face: a person's round picture at the size it's given.
    public init(
        bars: [RackBar], mine: Int?, people: [LevelStander], light: TrailLight, top: CGFloat = 0, settled: Bool = false,
        spoken: @escaping (Int) -> String = { _ in "" }, onTap: @escaping (Int) -> Void = { _ in },
        @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.bars = bars
        self.mine = mine
        self.people = people
        self.light = light
        self.top = top
        self.settled = settled
        self.spoken = spoken
        self.onTap = onTap
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let layout = RackLayout(size: proxy.size, top: top, bars: bars)
            ZStack(alignment: .topLeading) {
                RackLand(layout: layout, light: light, level: settled || risen ? Double(mine ?? 2) : -0.6)
                Canvas { context, _ in
                    RackPainter(layout: layout, bars: bars, mine: mine, light: light).paint(in: context)
                }
                .accessibilityHidden(true)
                names(layout)
                ForEach(RackCrowd.all(people, bars: bars, layout: layout)) { pin($0) }
            }
        }
        .clipped()
        .motion(.layout, value: risen)
        .motion(.layout, value: mine)
        .onAppear { risen = true }
    }

    private func names(_ layout: RackLayout) -> some View {
        ForEach(bars.indices, id: \.self) { level in
            let lines =
                layout.stacksNames
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.s1))
            lines {
                Text(verbatim: bars[level].name)
                    .font(level == mine ? .topsetHeadline : .topsetCallout)
                if let weight = bars[level].weight {
                    Text(verbatim: weight).font(.topsetFootnote).monospacedDigit()
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(light.ink)
            .inFixedShape()
            .frame(width: layout.nameWidth, alignment: .leading)
            .position(x: Space.s5 + layout.nameWidth / 2, y: layout.height(of: Double(level)))
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(level == mine ? .isSelected : [])
            .accessibilitySortPriority(Double(level))
        }
    }

    private func pin(_ crowd: RackCrowd) -> some View {
        let frame = crowd.outline.frame
        return Button {
            onTap(crowd.level)
        } label: {
            ZStack {
                PinBody(outline: crowd.outline, light: light, sunOnRight: true)
                ForEach(crowd.faces) { person in
                    face(person.id, crowd.faceSize)
                        .position(x: person.middle.x - frame.minX, y: person.middle.y - frame.minY)
                }
            }
            .frame(width: frame.width, height: frame.height)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .position(x: frame.midX, y: frame.midY)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(Text("People at \(bars[crowd.level].name)"))
        .accessibilityValue(Text(verbatim: spoken(crowd.level)))
    }
}

/// The sky, the plate behind a level's bar and two low hills, with the plate
/// part of the way up while it climbs.
private struct RackLand: View, Animatable {
    let layout: RackLayout
    let light: TrailLight
    var level: Double

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let painter = LandPainter(size: size, light: light, sun: layout.sun(at: level))
            painter.sky(bands: RackInks(light).sky, in: context)
            // Low on the leading side, where the levels' names are.
            let rise = { (steps: CGFloat) in (layout.ground - layout.step * steps) / max(size.height, 1) }
            painter.mountains(
                .init(
                    peaks: [Peak(0.08, rise(0.16), 0.3, 0.4), Peak(0.98, rise(0.62), 0.5, 0.4)], inks: light.far,
                    foot: layout.ground + 4), in: context)
            painter.mountains(
                .init(peaks: [Peak(0.4, rise(0.12), 0.4, 0.5)], inks: light.near, foot: layout.ground + 6, seed: 40),
                in: context)
            let edge = { (x: CGFloat) in layout.ground + 1.5 * sin(x / max(size.width, 1) * 6) }
            context.fill(LandPainter.below(size, edge), with: .color(light.ground))
            context.stroke(
                LandPainter.along(from: -4, to: size.width + 4, edge), with: .color(light.edge), lineWidth: 1.4)
            painter.grain(in: context)
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    let loads: [[Double]] = [[35, 5], [45, 25], [45, 45, 10], [45, 45, 45, 10], [45, 45, 45, 45, 10]]
    let names = ["Beginner", "Novice", "Intermediate", "Advanced", "Elite"]
    StrengthRack(
        bars: zip(names, loads).map { name, load in
            RackBar(name: name, weight: "142", load: .plates(load.map { WeightPlate($0, metric: false) }))
        }, mine: 2, people: (0..<9).map { LevelStander(id: "\($0)", level: $0 < 7 ? 2 : 3) }, light: .day, top: 160
    ) { _, size in
        Circle().fill(Palette.plateRed).frame(width: size, height: size)
    }
}
