import SwiftUI

/// The same program run by a few people, each with a loading pin for their week. A look at the stacks says
/// who has done what: over a card it is one picture, and over a whole screen every plate has its workout's
/// name on it and opens that workout.
public struct WeekPins: View {
    private let pins: [WeekPin]
    private let light: TrailLight
    private let place: PicturePlace
    private let hasFaces: Bool
    private let onOpen: ((WeekPin.Place) -> Void)?

    /// - Parameters:
    ///   - place: a whole screen names the plates.
    ///   - hasFaces: stands each person under their pin.
    ///   - onOpen: a tap on a plate; nil leaves the plates as a picture.
    public init(
        _ pins: [WeekPin], light: TrailLight, place: PicturePlace = .card, hasFaces: Bool = true,
        onOpen: ((WeekPin.Place) -> Void)? = nil
    ) {
        self.pins = pins
        self.light = light
        self.place = place
        self.hasFaces = hasFaces
        self.onOpen = onOpen
    }

    private var isScreen: Bool { place != .card }
    private var face: CGFloat { isScreen ? 56 : 44 }

    private func shape(_ size: CGSize) -> PinShape {
        let details = pins.contains { $0.detail != nil }
        let people = hasFaces ? face + (details ? 52 : 32) : 0
        let most = pins.map(\.places.count).max() ?? 0
        guard case .screen(let covered, let words) = place else {
            return PinShape(size: size, pins: pins.count, places: most, top: Space.s4, people: people)
        }
        return PinShape(size: size, pins: pins.count, places: most, top: words, covered: covered, people: people)
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = shape(proxy.size)
            ZStack(alignment: .topLeading) {
                Arriving { progress in
                    Canvas { context, _ in
                        PinPainter(shape: shape, pins: pins, light: light, landing: progress).paint(in: context)
                    }
                }
                .accessibilityHidden(true)
                ForEach(Array(pins.enumerated()), id: \.element.id) { index, pin in
                    if isScreen { names(on: pin, index: index, shape: shape) }
                    if hasFaces {
                        person(pin)
                            .frame(width: shape.column)
                            .position(x: shape.across(index), y: shape.ground + Space.s3 + shape.people / 2)
                    }
                }
            }
        }
        .clipped()
    }

    // MARK: Plates

    @ViewBuilder
    private func names(on pin: WeekPin, index: Int, shape: PinShape) -> some View {
        ForEach(Array(pin.places.enumerated()), id: \.element.id) { place, workout in
            let rect = shape.plate(pin: index, place: place)
            Group {
                if workout.isDone, let onOpen {
                    Button {
                        onOpen(workout)
                    } label: {
                        name(workout, on: pin, isNarrow: shape.isNarrow)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Opens the workout"))
                } else {
                    name(workout, on: pin, isNarrow: shape.isNarrow)
                }
            }
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
        }
    }

    private func name(_ workout: WeekPin.Place, on pin: WeekPin, isNarrow: Bool) -> some View {
        Text(verbatim: workout.name)
            .font(isNarrow ? .topsetFootnote.weight(.semibold) : .topsetHeadline)
            .foregroundStyle(workout.isDone ? pin.color.ink : light.ink)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Space.s2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
            .inFixedShape()
            .accessibilityLabel(Text(verbatim: "\(pin.name), \(workout.name)"))
            .accessibilityValue(workout.isDone ? Text("Done") : Text("To do"))
    }

    // MARK: People

    private func person(_ pin: WeekPin) -> some View {
        VStack(spacing: 0) {
            picture(pin)
            Text(verbatim: pin.name).font(.topsetHeadline).padding(.top, Space.s1)
            if let detail = pin.detail {
                Text(verbatim: detail).font(.topsetFootnote).opacity(0.9)
            }
        }
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .inFixedShape()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func picture(_ pin: WeekPin) -> some View {
        switch pin.owner {
        case .me: FriendFace(id: "me", name: pin.name, me: true, size: face, color: pin.color)
        case .friend: FriendFace(id: pin.id, name: pin.name, size: face, color: pin.color)
        case .open:
            Image(systemName: "plus")
                .font(.topsetSymbolCard.weight(.semibold))
                .foregroundStyle(Palette.accentText)
                .frame(width: face, height: face)
                .background(.white, in: .circle)
                .accessibilityHidden(true)
        }
    }
}

#Preview {
    let days = ["Heavy Upper", "Heavy Lower", "Light Upper", "Light Lower"]
    let pin = { (id: String, owner: WeekPin.Owner, color: PlateColor, done: Int) in
        WeekPin(
            id: id, owner: owner, name: id, color: color,
            places: days.enumerated().map { WeekPin.Place(id: $1, name: $1, isDone: $0 < done) })
    }
    VStack(spacing: 0) {
        WeekPins(
            [pin("You", .me, .blue, 2), pin("Maya", .friend, .red, 3)], light: .day,
            place: .screen(covered: 80, words: 100)
        ) { _ in }
        WeekPins([pin("Connor", .friend, .red, 4), pin("You", .open, .blue, 0)], light: .dusk).frame(height: 300)
    }
}
