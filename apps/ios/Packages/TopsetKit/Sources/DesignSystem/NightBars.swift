import SwiftUI

/// Two weeks of sleep, for a page's night sky: a bar for each night, and one line
/// across them at the usual. A night nothing recorded leaves its place empty. It says nothing to VoiceOver: the words beside it do.
struct NightBars: View {
    private let nights: [Double?]
    private let usual: Double?
    private let dates: (first: String, last: String)

    nonisolated static let height: CGFloat = 164

    /// - Parameters:
    ///   - nights: minutes asleep, oldest first; nil where nothing was recorded.
    ///   - usual: minutes the lifter usually sleeps.
    ///   - dates: the first night's and the last one's.
    init(_ nights: [Double?], usual: Double?, dates: (first: String, last: String)) {
        self.nights = nights
        self.usual = usual
        self.dates = dates
    }

    var body: some View {
        GeometryReader { proxy in
            Arriving { progress in
                Canvas { context, size in
                    NightBarsShape(size: size, nights: nights, usual: usual, sky: 12, grown: progress)
                        .paint(in: context)
                }
            }
            HStack {
                Text(verbatim: dates.first)
                Spacer(minLength: Space.s2)
                Text(verbatim: dates.last)
            }
            .font(.topsetFootnote.weight(.semibold))
            .foregroundStyle(.white)
            .inFixedShape()
            .padding(.horizontal, NightBarsShape.edge)
            .frame(height: NightBarsShape.ground)
            .position(x: proxy.size.width / 2, y: proxy.size.height - NightBarsShape.ground / 2)
        }
        .frame(height: Self.height)
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Where each night stands.
struct NightBarsShape {
    let size: CGSize
    let nights: [Double?]
    let usual: Double?
    /// The room kept clear beside the nights, for words on the leading side.
    var leading = NightBarsShape.edge
    var trailing = NightBarsShape.edge
    /// The strip under them.
    var foot = NightBarsShape.ground
    /// Sky kept clear over the tallest bar.
    var sky: CGFloat = 48
    /// How far the nights have come up, from 0 to 1.
    var grown = 1.0

    /// The strip the dates stand on.
    static let ground: CGFloat = 28
    static let edge: CGFloat = 16

    private var step: CGFloat { (size.width - leading - trailing) / CGFloat(max(nights.count, 1)) }
    private var width: CGFloat { step * 0.72 }
    private var floor: CGFloat { size.height - foot }
    var corner: CGFloat { min(6, width / 3) }

    /// Points for a minute: the longest night, or the usual, just reaches the sky kept clear.
    private var scale: CGFloat {
        let most = max(nights.compactMap(\.self).max() ?? 0, usual ?? 0, 1)
        return (floor - sky) / CGFloat(most)
    }

    func bar(_ night: Int) -> CGRect? {
        nights[night].map { column(night, minutes: $0 * Turns.share(night, of: nights.count, at: grown)) }
    }

    /// The height of the usual, right across the nights; nil when there is none, or nothing to set against it.
    var usualLine: CGFloat? {
        guard let usual, nights.contains(where: { $0 != nil }) else { return nil }
        return floor - CGFloat(usual) * scale
    }

    func middle(of night: Int) -> CGFloat { leading + step * (CGFloat(night) + 0.5) }

    /// Down past the ground's edge, so its feet are square.
    private func column(_ night: Int, minutes: Double) -> CGRect {
        let height = CGFloat(minutes) * scale
        let left = leading + step * CGFloat(night) + (step - width) / 2
        return CGRect(x: left, y: floor - height, width: width, height: height + corner)
    }
}

extension NightBarsShape {
    /// Every night's bar, and over them the line at the usual.
    ///
    /// - Parameter last: the inks of the last night's, top to bottom, when it stands out.
    func paint(last: [Color]? = nil, in context: GraphicsContext) {
        // The top of a bar is lighter, under the moon.
        let inks = [Palette.accent.mix(with: .white, by: 0.35), Palette.accent]
        for night in nights.indices {
            guard let bar = bar(night) else { continue }
            context.fill(
                Path(roundedRect: bar, cornerRadius: corner),
                with: LandPainter.down(
                    (night == nights.count - 1 ? last : nil) ?? inks, from: bar.minY, to: bar.maxY))
            // Moonlight along the top.
            context.fill(
                Path(
                    roundedRect: CGRect(
                        x: bar.minX + corner * 0.6, y: bar.minY + 1, width: bar.width - corner * 1.2, height: 1.4),
                    cornerRadius: 0.7),
                with: .color(.white.opacity(0.6)))
        }
        if let usualLine {
            let line = CGRect(x: leading, y: usualLine - 0.75, width: size.width - leading - trailing, height: 1.5)
            // A dark edge keeps it in sight across last night's white bar.
            context.fill(Path(line.insetBy(dx: 0, dy: -0.75)), with: .color(.black.opacity(0.35)))
            context.fill(Path(line), with: .color(.white))
        }
    }

    /// The bars to come, before anything is recorded.
    func paintAhead(in context: GraphicsContext) {
        for bar in nights.indices.compactMap({ bar($0) }) {
            context.fill(Path(roundedRect: bar, cornerRadius: corner), with: .color(.white.opacity(0.22)))
        }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        NightBars(
            [410, 340, 350, 335, 345, 360, 350, nil, 340, 355, 330, 345, 365, 350], usual: 420,
            dates: ("Dec 22", "Jan 4"))
        NightBars([430, 425, 410, 440, 420, 415, 435], usual: nil, dates: ("Dec 21", "Dec 27"))
    }
    .padding()
    .background(TrailLight.night.ground)
}
