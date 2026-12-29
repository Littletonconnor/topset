import Contracts
import DesignSystem
import Store
import Training

extension Prescription {
    /// Each side's plates, when it goes on a straight bar at a weight known now.
    func barPlates(gym: GymInput) -> [WeightPlate]? {
        guard case .load(let pounds) = target,
            case .bar(let plates) = LiftLoad(Catalog.exercise(exerciseID), loadLb: pounds, gym: gym)
        else { return nil }
        return plates.map { WeightPlate($0, metric: WeightUnit.current == .kilograms) }
    }
}
