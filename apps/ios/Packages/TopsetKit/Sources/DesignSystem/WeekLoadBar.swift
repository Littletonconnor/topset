import SwiftUI

/// The lifter's own week as a bar in front of the sun, which rises as the week fills: a plate for each day trained, lettered
/// with its workout, bare steel for the days still planned, and the count
/// beside it. It says nothing to VoiceOver: the week beside it does.
public struct WeekLoadBar: View {
    private let plates: [LoadedBar.Plate]
    private let planned: Int?
    private let caption: LocalizedStringKey
    private let light: TrailLight

    public static let height: CGFloat = 148

    /// - Parameters:
    ///   - plates: this week's days trained, oldest first.
    ///   - planned: the days planned, or nil without a plan, when the bar is never full.
    ///   - caption: what is counted, under the count.
    ///   - light: the sky's.
    public init(
        plates: [LoadedBar.Plate], planned: Int?, caption: LocalizedStringKey = "this week",
        light: TrailLight = .init(at: .now)
    ) {
        self.plates = plates
        self.caption = caption
        self.light = light
        self.planned = planned
    }

    /// Room on the bar: the plan, or always one more than is on it.
    public static func room(done: Int, planned: Int?) -> Int { planned.map { max($0, done) } ?? max(4, done + 1) }

    private var room: Int { Self.room(done: plates.count, planned: planned) }

    public var body: some View {
        LoadedBar(plates: plates, planned: room, leading: 104)
            .frame(height: Self.height)
            .background {
                WeekSky(light: light, share: Double(plates.count) / Double(room))
                    .motion(.weight, value: plates.count)
            }
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: "\(plates.count)")
                        .numberStyle(.xl)
                        .contentTransition(.numericText(value: Double(plates.count)))
                    if let planned, planned >= plates.count {
                        Text("of \(planned)").font(.topsetHeadline)
                    }
                    Text(caption).font(.topsetFootnote.weight(.semibold))
                }
                .motion(.number, value: plates.count)
                .onSky(light)
                .inFixedShape()
                .padding(Space.s4)
            }
            .accessibilityHidden(true)
    }
}

/// The land behind the bar, with the sun part of the way up.
private struct WeekSky: View, Animatable {
    let light: TrailLight
    /// How much of the week is done, from 0 to 1.
    var share: Double

    var animatableData: Double {
        get { share }
        set { share = newValue }
    }

    private static let mountains = [
        Peak(0.16, 0.72, 0.4, 0.45), Peak(0.52, 0.62, 0.45, 0.5), Peak(1, 0.56, 0.45, 0.4),
    ]

    var body: some View {
        Canvas { context, size in
            let ground = size.height * 0.88
            let radius = size.height * 0.44
            let sun = CGRect(
                center: CGPoint(x: size.width * 0.72, y: size.height * (0.78 - 0.3 * min(1, max(0, share)))),
                radius: radius)
            let painter = LandPainter(size: size, light: light, sun: sun, plate: light.wordPlate)
            painter.sky(bands: light.wordSky, in: context)
            painter.mountains(.init(peaks: Self.mountains, inks: light.far, foot: ground + 4), in: context)
            painter.haze(foot: ground, height: size.height * 0.3, opacity: 0.5, in: context)
            painter.ground(
                under: { ground + 1.5 * sin($0 / max(size.width, 1) * 6) }, from: ground, in: context)
            painter.grain(in: context)
        }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        WeekLoadBar(plates: [], planned: 4).cardSurface()
        WeekLoadBar(
            plates: [.init(color: .blue, name: "Squat"), .init(color: .blue, name: "Bench", gold: true)], planned: 4
        )
        .cardSurface()
        WeekLoadBar(plates: [.init(color: .blue, name: "Workout")], planned: nil).cardSurface()
    }
    .padding()
    .background(Palette.bg)
}
