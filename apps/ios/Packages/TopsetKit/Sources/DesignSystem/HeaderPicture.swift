import SwiftUI

/// What stands on the ground at the top of a page, under a `SkyHeader`'s words.
public enum HeaderPicture: Equatable, Sendable {
    /// A workout's lifts side by side, a plate under each for every set.
    case lifts([WorkoutFloor.Lift])
    /// The bar a new best was lifted on: one side's plates.
    case bar([WeightPlate])
    /// Lifts on the way to their goals.
    case pins([GoalPins.Pin])
    /// A kettlebell for each workout.
    case rack([KettlebellShelf])
    /// A plate for each workout of a lift, on up to four shelves. One height, however many there are.
    case plates([KettlebellShelf])
    /// A lift beside what goes on its bar: one side's plates.
    case loaded(String, [WeightPlate])
    /// One lifter, as large as the picture allows.
    case lifter(String)
    /// The land alone, for words with nothing to picture.
    case land

    /// How tall it stands over the ground on a page this wide.
    func height(width: CGFloat, in room: StandRoom = .header) -> CGFloat {
        switch self {
        case .lifts(let lifts): Self.floor(lifts, width: width, in: room).figure + WorkoutFloorShape.foot + Space.s4
        case .bar: 132
        case .loaded: Self.barHeight
        case .pins: room.pins + Space.s2
        case .rack(let shelves): KettlebellRack.height(shelves.count) + Space.s4
        case .plates: KettlebellRack.height(4, step: Self.plateStep(4)) + Space.s4
        case .lifter: room.alone + Space.s2
        case .land: room.land
        }
    }

    /// What the ground takes of the picture's own height.
    var foot: CGFloat {
        switch self {
        case .lifts: WorkoutFloorShape.foot
        case .bar: BentBarShape.foot
        case .pins, .rack, .plates, .loaded, .lifter, .land: 0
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
        case .bar: return (CGPoint(x: chart.midX, y: chart.maxY - 52), 74)
        case .loaded: return (CGPoint(x: chart.minX + chart.width * 0.74, y: chart.maxY - 72), 88)
        case .pins, .rack, .plates: return (CGPoint(x: chart.maxX - 78, y: chart.maxY - 96), 88)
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
    var onOpen: ((String) -> Void)?

    var body: some View {
        switch picture {
        case .lifts(let lifts): WorkoutFloor(lifts, light: light, tallest: room.line, hasLand: false)
        case .bar(let plates): BentBar(plates: plates, light: light, hasLand: false)
        case .pins(let pins):
            GoalPins(pins, light: light, height: room.pins).frame(maxHeight: .infinity, alignment: .bottom)
        case .rack(let shelves):
            KettlebellRack(shelves, light: light, onOpen: onOpen).frame(maxHeight: .infinity, alignment: .bottom)
        case .plates(let shelves):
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
