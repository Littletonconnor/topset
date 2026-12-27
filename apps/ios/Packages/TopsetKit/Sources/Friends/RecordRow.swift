import Contracts
import DesignSystem
import Store
import Training

/// The plates that show a record's weight.
enum RecordRow {
    /// - Parameter onTop: the weight went on a bar already loaded, so all of it is plates.
    static func plates(_ pounds: Double, onTop: Bool = false, unit: WeightUnit = .current) -> [WeightPlate] {
        let side =
            onTop
            ? NearestPlates.toGo(from: unit.standardGym.barLb, to: unit.standardGym.barLb + pounds, unit: unit)
            : NearestPlates.side(pounds, unit: unit)
        return side.map { WeightPlate($0, metric: unit == .kilograms) }
    }
}
