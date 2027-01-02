import SwiftUI

/// What stands on the ground at the top of a page, under a `SkyHeader`'s words.
public enum HeaderPicture: Equatable, Sendable {
    /// A workout's lifts side by side, a plate under each for every set.
    case lifts([WorkoutFloor.Lift])
    /// A lifter for each day of a week.
    case days([String])
    /// The bar a new best was lifted on: one side's plates.
    case bar([WeightPlate])
    /// Lifts on the way to their goals.
    case pins([GoalPins.Pin])
    /// A plate for each thing done, on a pin a week, a month or a lift, with room for at least so many.
    case plates([PlatePins.Pin], room: Int = 3)
    /// The end of a bar with a plate for each set done, and a white one for each there is room for.
    case sets(done: Int, toGo: Int)
    /// A bar for each night's sleep, oldest first, and a line at the usual.
    case nights([Double?], usual: Double?, first: String, last: String)
    /// A bar for each week of cardio, and who runs along the last.
    case weeks([WeekBars.Week], symbol: String)
    /// A kettlebell for each workout.
    case rack([KettlebellShelf])
    /// One thing on every day trained, a shelf a person or a week.
    case dayRack(DayRack)
    /// A plate for each lift that went up, stamped with how far.
    case gains(GainRack)
    /// A plate for each workout of a lift, on up to four shelves. One height, however many there are.
    case plateRack([KettlebellShelf])
    /// A lift beside what goes on its bar: one side's plates.
    case loaded(String, [WeightPlate])
    /// A bar on its rack with nothing on it yet: a workout with no lifts.
    case emptyBar
    /// What the lifter measures or trains with: a scale, a tape, their gym.
    case kit(OwnKit)
    /// One lifter, as large as the picture allows.
    case lifter(String)
    /// The land alone, for words with nothing to picture.
    case land

    /// How tall it stands over the ground on a page this wide.
    func height(width: CGFloat, in room: StandRoom = .header) -> CGFloat {
        switch self {
        case .lifts(let lifts): Self.floor(lifts, width: width, in: room).figure + WorkoutFloorShape.foot + Space.s4
        case .days(let lifts): Self.floor(days: lifts, width: width).figure + WorkoutFloorShape.foot + Space.s4
        case .bar: 132
        case .loaded: Self.barHeight
        case .pins: room.pins + Space.s2
        case .emptyBar: EmptyBar.height
        case .plates(let pins, let room): PlatePinsShape.height(pins, room: room) + Space.s2
        case .sets: SetBarShape.height
        case .nights: NightBars.height
        case .weeks: WeekBars.height
        case .rack(let shelves): KettlebellRack.height(shelves.count) + Space.s4
        case .dayRack(let rack): rack.height + Space.s4
        case .gains(let rack): rack.height + Space.s4
        case .kit(let kit): kit.height
        case .plateRack: KettlebellRack.height(4, step: Self.plateStep(4)) + Space.s4
        case .lifter: room.alone + Space.s2
        case .land: room.land
        }
    }

    /// What the ground takes of the picture's own height.
    var foot: CGFloat {
        switch self {
        case .lifts, .days: WorkoutFloorShape.foot
        case .bar: BentBarShape.foot
        case .nights: NightBarsShape.ground
        case .emptyBar: EmptyBar.foot
        case .weeks: WeekBarsShape.ground
        case .pins, .plates, .sets, .rack, .dayRack, .gains, .plateRack, .loaded, .kit, .lifter, .land: 0
        }
    }

    /// A row of pins or a rack, which stands clearest over low mountains.
    var isPins: Bool {
        switch self {
        case .plates, .dayRack, .gains, .emptyBar: true
        default: false
        }
    }

    /// The middle of the plate in the sky, behind what the picture is about.
    func plate(in chart: CGRect, room: StandRoom = .header) -> (middle: CGPoint, radius: CGFloat) {
        switch self {
        case .lifts(let lifts):
            let shape = Self.floor(lifts, width: chart.width, in: room)
            let first = shape.first
            return (
                CGPoint(x: chart.minX + first.x, y: chart.maxY - WorkoutFloorShape.foot - shape.figure * 0.5),
                max(shape.figure * 0.62, 56)
            )
        case .days(let lifts):
            // Behind the middle of the week.
            let shape = Self.floor(days: lifts, width: chart.width)
            let middle = shape.column(max(lifts.count - 1, 0) / 2).midX
            return (
                CGPoint(x: chart.minX + middle, y: chart.maxY - WorkoutFloorShape.foot - shape.figure * 0.5),
                max(shape.figure * 0.62, 70)
            )
        case .bar: return (CGPoint(x: chart.midX, y: chart.maxY - 52), 74)
        case .loaded: return (CGPoint(x: chart.minX + chart.width * 0.74, y: chart.maxY - 72), 88)
        case .emptyBar: return (CGPoint(x: chart.midX, y: chart.maxY - 86), 80)
        case .sets: return (CGPoint(x: chart.minX + chart.width * 0.75, y: chart.maxY - 78), 100)
        // Beside the words, clear of the nights.
        case .nights: return (CGPoint(x: chart.maxX - 48, y: chart.minY - Space.s6), 26)
        case .weeks(let weeks, _):
            let shape = WeekBarsShape(size: chart.size, amounts: weeks.map(\.amount))
            return (CGPoint(x: chart.minX + shape.runner.x, y: chart.minY + shape.runner.y + 8), 40)
        case .kit(let kit):
            // Under the words, which at night are as white as the moon.
            let plate = kit.plate(in: chart)
            return (CGPoint(x: plate.middle.x, y: max(plate.middle.y, chart.minY + plate.radius)), plate.radius)
        case .pins, .plates, .rack, .dayRack, .plateRack: return (CGPoint(x: chart.maxX - 78, y: chart.maxY - 96), 88)
        // The plates on the rack are the only ones to look at.
        case .gains: return (CGPoint(x: chart.maxX - 78, y: chart.maxY - 96), 0)
        // Alone in a small sky it is low, as the sun or the moon is; on a page of its own it is what there is to see.
        case .land where room.land == StandRoom.header.land:
            return (CGPoint(x: chart.maxX - 78, y: chart.maxY - 30), 60)
        case .land: return (CGPoint(x: chart.midX, y: chart.midY - Space.s4), room.land * 0.42)
        case .lifter:
            return (
                CGPoint(x: chart.minX + chart.width * room.across, y: chart.maxY - room.alone / 2), room.alone * 0.61
            )
        }
    }

    /// From one shelf of plates to the next: a month's few stand large, a year's fit four shelves.
    static func plateStep(_ shelves: Int) -> CGFloat {
        switch shelves {
        case ...1: 84
        case 2, 3: KettlebellRackShape.usual
        default: 45
        }
    }

    /// A bar from its end, over the ground its plates stand on.
    static let barHeight: CGFloat = 156
    /// Where the lifter beside a bar stands across the page, and where the bar starts.
    static let besideBar: (lifter: CGFloat, bar: CGFloat) = (0.21, 0.38)

    static func floor(days lifts: [String], width: CGFloat) -> WorkoutFloorShape {
        WorkoutFloorShape(
            size: CGSize(width: width, height: 132 + WorkoutFloorShape.foot + Space.s4), count: lifts.count,
            tallest: 132)
    }

    static func floor(_ lifts: [WorkoutFloor.Lift], width: CGFloat, in room: StandRoom = .header) -> WorkoutFloorShape {
        WorkoutFloorShape(
            size: CGSize(width: width, height: room.line + WorkoutFloorShape.foot + Space.s4),
            count: min(lifts.count, WorkoutFloor.most), tallest: room.line)
    }
}

/// Draws a `HeaderPicture` on whatever sky is behind it.
struct HeaderPictureView: View {
    let picture: HeaderPicture
    let light: TrailLight
    var room = StandRoom.header
    var opens: KettlebellRack.Opens?

    var body: some View {
        switch picture {
        case .lifts(let lifts): WorkoutFloor(lifts, light: light, tallest: room.line, hasLand: false)
        case .days(let lifts):
            WorkoutFloor(
                lifts.map { .init($0, sets: 0) }, light: light, tallest: 132, hasLand: false, most: lifts.count)
        case .bar(let plates): BentBar(plates: plates, light: light, hasLand: false)
        case .pins(let pins):
            GoalPins(pins, light: light, height: room.pins).frame(maxHeight: .infinity, alignment: .bottom)
        case .plates(let pins, let room):
            PlatePins(pins, room: room, light: light, onOpen: opens?.tap)
                .frame(height: PlatePinsShape.height(pins, room: room))
                .frame(maxHeight: .infinity, alignment: .bottom)
        case .sets(let done, let toGo): SetBar(done: done, toGo: toGo, light: light)
        case .nights(let nights, let usual, let first, let last): NightBars(nights, usual: usual, dates: (first, last))
        case .weeks(let weeks, let symbol): WeekBars(weeks, symbol: symbol, light: light)
        case .rack(let shelves):
            KettlebellRack(shelves, light: light, opens: opens).frame(maxHeight: .infinity, alignment: .bottom)
        case .dayRack(let rack):
            DayRackView(rack: rack, light: light, opens: opens).frame(maxHeight: .infinity, alignment: .bottom)
        case .gains(let rack):
            GainRackView(rack: rack, light: light, onOpen: opens?.tap)
                .frame(maxHeight: .infinity, alignment: .bottom)
        case .plateRack(let shelves):
            if shelves.isEmpty {
                Color.clear
            } else {
                KettlebellRack(shelves, light: light, step: HeaderPicture.plateStep(shelves.count))
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        case .loaded(let id, let plates):
            GeometryReader { proxy in
                lifter(id, size: proxy.size, across: HeaderPicture.besideBar.lifter, tall: 104)
                WeightBar(plates: plates, leading: proxy.size.width * HeaderPicture.besideBar.bar)
            }
            .accessibilityHidden(true)
        case .emptyBar: EmptyBar(light: light)
        case .kit(let kit): OwnKitView(kit: kit, light: light)
        case .lifter(let id):
            GeometryReader { proxy in
                lifter(id, size: proxy.size, across: room.across, tall: room.alone)
            }
            .accessibilityHidden(true)
        case .land: Color.clear
        }
    }

    private func lifter(_ id: String, size: CGSize, across: CGFloat, tall: CGFloat) -> some View {
        LitLifter(
            drawing: ExerciseIconMap.drawing(for: id), light: light,
            layout: LiftSceneLayout(size: size, across: across, share: tall / max(size.height, 1), clear: -3))
    }
}
