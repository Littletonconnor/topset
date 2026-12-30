import CoreGraphics

/// One level on the strength rack: its name, what it takes, and the weight drawn for it.
public struct RackBar: Equatable, Sendable {
    public enum Load: Equatable, Sendable {
        /// The plates on each side of a barbell, heaviest first.
        case plates([WeightPlate])
        /// A pair of dumbbells, `size` of the way from the lightest drawn to the heaviest.
        case dumbbells(size: Double)
    }

    public let name: String
    /// "from 142 lb"; nil while nobody knows what it takes for this lifter.
    public let weight: String?
    /// "142 lb", for beside the name where the bars are close together.
    let short: String?
    public let load: Load

    public init(name: String, weight: String?, short: String? = nil, load: Load) {
        self.name = name
        self.weight = weight
        self.short = short ?? weight
        self.load = load
    }

    var isDumbbells: Bool {
        if case .dumbbells = load { true } else { false }
    }

    /// Its plates seen from the side, from the collar out, at full size.
    var edges: [CGSize] {
        guard case .plates(let plates) = load else { return [] }
        return plates.map { plate in
            let size = WeightPlate.sizes[plate.size]
            // As thick as they look from the side in a rack 400 points wide; as tall as a share of a full plate.
            return CGSize(
                width: size.thickness / WeightPlate.sizes[0].thickness * 11, height: size.radius / BarPlate.fullSize)
        }
    }
}
