import SwiftUI

/// The strength rack: barbells with one row of faces and two, and dumbbells before anyone's level is known.
extension ComponentGallery {
    @MainActor static var strengthRacks: some View {
        let names = ["Beginner", "Novice", "Intermediate", "Advanced", "Elite"]
        let loads: [[Double]] = [[25, 2.5], [45, 10, 5], [45, 45, 10], [45, 45, 45, 5], [45, 45, 45, 45, 10]]
        let barbells = zip(names, zip(["100", "165", "245", "325", "425"], loads)).map { name, bar in
            RackBar(name: name, weight: bar.0, load: .plates(bar.1.map { WeightPlate($0, metric: false) }))
        }
        let dumbbells = zip(names, [0.34, 0.47, 0.63, 0.81, 1]).map { name, size in
            RackBar(name: name, weight: nil, load: .dumbbells(size: size))
        }
        let crowd = [(2, 3), (3, 1), (1, 7)].flatMap { level, count in
            (0..<count).map { LevelStander(id: "\(level)-\($0)", level: level) }
        }
        return VStack(spacing: Space.s4) {
            StrengthRack(
                bars: barbells, mine: 2, own: "Est. max 266", people: crowd, light: .day, settled: true,
                face: strengthFace
            )
            .frame(height: 460)
            StrengthRack(
                bars: dumbbells, mine: nil, people: [LevelStander(id: "3-0", level: 3)], light: .dusk, settled: true,
                face: strengthFace
            )
            .frame(height: 400)
        }
    }

    private static func strengthFace(_ id: String, size: CGFloat) -> some View {
        Circle().fill(id.hasSuffix("0") ? Palette.plateBlue : Palette.plateRed).frame(width: size, height: size)
    }
}
