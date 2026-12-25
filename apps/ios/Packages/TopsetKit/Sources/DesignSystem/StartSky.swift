import SwiftUI

/// When the lifter started each of their last workouts, as dots on the sky:
/// higher is earlier. A dashed line shows when the reminder comes. At the
/// largest text sizes only the words are left.
public struct StartSky: View {
    /// One workout.
    public struct Dot: Hashable, Sendable {
        /// Minutes after midnight.
        let minutes: Int
        /// "Nov 30".
        let day: String

        public init(minutes: Int, day: String) {
            self.minutes = minutes
            self.day = day
        }
    }

    /// The reminder's time, and how it reads.
    public struct Line: Hashable, Sendable {
        let minutes: Int
        let text: String

        public init(minutes: Int, text: String) {
            self.minutes = minutes
            self.text = text
        }
    }

    private let title: String
    private let detail: String?
    private let dots: [Dot]
    private let line: Line
    private let light: TrailLight
    @Environment(\.dynamicTypeSize) private var typeSize

    static let height: CGFloat = 216
    /// The ground, dark enough for the dates.
    static let ground: CGFloat = 36
    /// Where the earliest and the latest thing on the sky stand.
    static let highest: CGFloat = 92
    static let lowest: CGFloat = 156

    /// - Parameters:
    ///   - title: "You start around 6 PM".
    ///   - dots: oldest first.
    public init(title: String, detail: String? = nil, dots: [Dot], line: Line, light: TrailLight) {
        self.title = title
        self.detail = detail
        self.dots = dots
        self.line = line
        self.light = light
    }

    public var body: some View {
        if typeSize.isAccessibilitySize {
            words(Palette.ink).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, Space.s1)
        } else {
            GeometryReader { proxy in picture(proxy.size) }
                .frame(height: Self.height)
                .overlay(alignment: .topLeading) { words(light.ink).padding([.top, .leading], Space.s4) }
                .clipShape(.rect(cornerRadius: Radius.xl))
                .accessibilityElement(children: .combine)
        }
    }

    private func words(_ ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title).font(.topsetTitle2).accessibilityAddTraits(.isHeader)
            if let detail { Text(verbatim: detail).font(.topsetFootnote) }
        }
        .foregroundStyle(ink)
    }

    private func picture(_ size: CGSize) -> some View {
        let tag: CGFloat = 84
        let reminder = y(line.minutes)
        return ZStack(alignment: .topLeading) {
            SkyLand(
                light: light, floor: size.height - Self.ground, plate: CGPoint(x: size.width - 56, y: 84), radius: 44)
            Path { path in
                path.move(to: CGPoint(x: Space.s4, y: reminder))
                path.addLine(to: CGPoint(x: size.width - tag - Space.s4, y: reminder))
            }
            .stroke(light.ink.opacity(0.7), style: StrokeStyle(lineWidth: 1.5, dash: [3, 4]))
            ForEach(Array(dots.enumerated()), id: \.offset) { index, dot in
                Circle().fill(Palette.accent).strokeBorder(.white, lineWidth: 2).frame(width: 14, height: 14)
                    .position(x: x(index, across: size.width - tag - Space.s4), y: y(dot.minutes))
            }
            Text(verbatim: line.text).font(.topsetFootnote.weight(.semibold)).foregroundStyle(.white)
                .frame(width: tag, height: 28)
                .background(LiftSceneInk.tag, in: .capsule)
                .position(x: size.width - Space.s3 - tag / 2, y: reminder)
            HStack {
                Text(verbatim: dots.first?.day ?? "")
                Spacer()
                Text(verbatim: dots.last?.day ?? "")
            }
            .font(.topsetFootnote.weight(.semibold)).foregroundStyle(.white)
            .padding(.horizontal, Space.s4)
            .frame(width: size.width, height: Self.ground)
            .offset(y: size.height - Self.ground)
        }
        .inFixedShape()
    }

    private func x(_ index: Int, across width: CGFloat) -> CGFloat {
        Space.s6 + (width - Space.s6 * 2) * CGFloat(index) / CGFloat(max(dots.count - 1, 1))
    }

    /// Down the sky as the day goes on. An hour and a half fills it at least, so a few minutes' difference looks small.
    func y(_ minutes: Int) -> CGFloat {
        let all = dots.map(\.minutes) + [line.minutes]
        let first = all.min() ?? minutes
        let span = max((all.max() ?? minutes) - first, 90)
        return Self.highest + (Self.lowest - Self.highest) * CGFloat(minutes - first) / CGFloat(span)
    }
}

/// The dark tag on a picture, the same in light and dark mode.
private enum LiftSceneInk {
    static let tag = TrailLight.color(0x0B2B3A)
}

#Preview {
    StartSky(
        title: "You start around 6 PM",
        dots: [1072, 1085, 1064, 1078, 1120, 1074].map { .init(minutes: $0, day: "Dec 4") },
        line: .init(minutes: 1050, text: "5:30 PM"), light: .day
    )
    .padding()
}
