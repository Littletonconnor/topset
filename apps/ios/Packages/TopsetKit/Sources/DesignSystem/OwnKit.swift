import SwiftUI

/// What the lifter measures with, or trains with, standing on the ground at the top of its own page.
public enum OwnKit: Equatable, Sendable {
    /// Their scale, the hand at the weight now.
    case scale(ScaleDial.Reading?)
    /// A tape measure pulled out to the last reading.
    case tape(TapeMeasure.Reading)
    /// The gym's machines, racks and weights in a row.
    case gym([GymFloor.Piece])
    /// Every dumbbell on the rack, by the number on its head.
    case dumbbells([String])
    /// One of each plate, face on.
    case plates([WeightPlate])

    /// The most dumbbells the rack has room to number.
    public static let mostDumbbells = DumbbellRackShape.most

    var height: CGFloat {
        switch self {
        case .scale(let reading): ScaleDialShape.height(hasGoal: reading?.goal != nil)
        case .tape: TapeMeasureShape.height
        case .gym: GymFloorShape.height
        case .dumbbells: DumbbellRackShape.height
        case .plates: PlateRowShape.height
        }
    }

    /// The plate in the sky behind it.
    func plate(in chart: CGRect) -> (middle: CGPoint, radius: CGFloat) {
        switch self {
        // The dial stands where the sun would be.
        case .scale: (CGPoint(x: chart.midX, y: chart.maxY - 4), 100)
        case .tape: (CGPoint(x: chart.maxX - 70, y: chart.maxY - 104), 104)
        case .gym: (CGPoint(x: chart.minX + chart.width * 0.45, y: chart.maxY - 100), 96)
        case .dumbbells: (CGPoint(x: chart.maxX - 84, y: chart.maxY - 128), 92)
        case .plates: (CGPoint(x: chart.maxX - 100, y: chart.maxY - 94), 92)
        }
    }
}

/// Draws an `OwnKit` on whatever sky is behind it.
struct OwnKitView: View {
    let kit: OwnKit
    let light: TrailLight

    var body: some View {
        switch kit {
        case .scale(let reading): ScaleDial(reading, light: light)
        case .tape(let reading): TapeMeasure(reading, light: light)
        case .gym(let pieces): GymFloor(pieces, light: light)
        case .dumbbells(let weights): DumbbellRack(weights, light: light)
        case .plates(let plates): PlateRow(plates, light: light)
        }
    }
}
