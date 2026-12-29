import SwiftUI

/// Loading pins side by side with a plate for each thing done: a week's workouts, a month's days, the weight a lift
/// has gained. Gold is a new best or what went on, and white is still to come. What each pin is stands on the ground
/// under it, in `PlatePins.Names`.
public struct PlatePins: View {
    public enum Plate: Equatable, Sendable {
        case done, best, ahead
    }

    public struct Pin: Identifiable, Equatable, Sendable {
        public let id: String
        /// From the ground up.
        let plates: [Plate]
        /// "4", or "Squat".
        let label: String
        /// A second line under it: "80 lb".
        let detail: String?
        /// "Week 4, this week, 2 of 4 workouts done".
        let spoken: String
        /// An easy week's plates are smaller.
        let isEasy: Bool
        /// The first pin of a group, which stands a little apart from the one before.
        let startsGroup: Bool

        /// - Parameters:
        ///   - done: every plate that isn't still to come, the gold ones among them.
        ///   - best: the gold ones, on top of the blue.
        public init(
            id: String, label: String, detail: String? = nil, done: Int, best: Int = 0, ahead: Int = 0,
            spoken: String, isEasy: Bool = false, startsGroup: Bool = false
        ) {
            self.id = id
            self.label = label
            self.detail = detail
            let gold = min(max(best, 0), max(done, 0))
            plates =
                Array(repeating: .done, count: max(done, 0) - gold) + Array(repeating: .best, count: gold)
                + Array(repeating: .ahead, count: max(ahead, 0))
            self.spoken = spoken
            self.isEasy = isEasy
            self.startsGroup = startsGroup
        }

        /// The plates that are on, not the ones to come.
        var landed: Int { plates.count { $0 != .ahead } }
    }

    /// Room that keeps one height however many plates land, for pins whose counts are still being read.
    public nonisolated static let tall = 6

    /// Stands in for the pins under a page's sky until they are read, so their names keep their place.
    public static let waiting = [Pin(id: "", label: " ", done: 0, spoken: "")]

    private let pins: [Pin]
    private let room: Int
    private let light: TrailLight
    private let onOpen: ((String) -> Void)?
    /// The pins before the last change, how many changes there have been, and how many have played.
    @State private var before: [Pin] = []
    @State private var changes = 1
    @State private var played = 0.0
    @Environment(\.isSettled) private var isSettled

    /// - Parameters:
    ///   - room: the plates a pin has room for at least.
    ///   - onOpen: a tap on a pin, with its id.
    init(
        _ pins: [Pin], room: Int = PlatePinsShape.fewest, light: TrailLight, onOpen: ((String) -> Void)? = nil
    ) {
        self.pins = pins
        self.room = room
        self.light = light
        self.onOpen = onOpen
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = PlatePinsShape(width: proxy.size.width, height: proxy.size.height, pins: pins, room: room)
            ZStack(alignment: .topLeading) {
                LandingPins(
                    painter: PlatePinsPainter(shape: shape, pins: pins, before: before, light: light),
                    landing: isSettled ? 1 : played - Double(changes) + 1)
                if let onOpen {
                    ForEach(Array(pins.enumerated()), id: \.element.id) { index, pin in
                        Button {
                            onOpen(pin.id)
                        } label: {
                            Color.clear.contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(verbatim: pin.spoken))
                        .frame(width: shape.column, height: proxy.size.height)
                        .offset(x: shape.across(index) - shape.column / 2)
                    }
                }
            }
        }
        // The names under it say the same.
        .accessibilityHidden(true)
        .onAppear {
            guard played == 0 else { return }
            Motion.animate(.weight) { played = Double(changes) }
        }
        .onChange(of: pins) { old, _ in
            before = old
            changes += 1
            Motion.animate(.weight) { played = Double(changes) }
        }
    }
}

#Preview {
    let weeks = [(4, 1), (4, 0), (4, 2), (2, 1), (0, 0), (0, 0)].enumerated().map { index, week in
        PlatePins.Pin(
            id: "\(index)", label: "\(index + 1)", done: week.0, best: week.1, ahead: 4 - week.0, spoken: "")
    }
    let months = (1...12).map {
        PlatePins.Pin(id: "\($0)", label: "\($0)", done: 6 + $0 % 5, best: 2, spoken: "", startsGroup: $0 == 5)
    }
    VStack(spacing: 0) {
        ForEach([weeks, months], id: \.first?.plates.count) { pins in
            PlatePins(pins, light: .day).frame(height: PlatePinsShape.height(pins))
                .background(TrailLight.color(0x9CCFE8))
            PlatePins.Names(pins, light: .day, selected: "3", groups: [], note: "A plate for each workout.")
                .padding(.vertical, Space.s3)
                .background(TrailLight.day.ground)
        }
    }
}
