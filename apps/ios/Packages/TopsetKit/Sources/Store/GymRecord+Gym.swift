import Contracts
import Foundation

extension GymRecord {
    /// What PUT /v1/gyms/{id} sends for one of the lifter's gyms.
    init?(gym: Gym) {
        guard let id = GymID(rawValue: gym.id) else { return nil }
        let name = gym.name.trimmingCharacters(in: .whitespaces)
        self.init(
            id: id,
            name: name.isEmpty ? Gym.usualName : String(name.prefix(40)),
            isDefault: gym.isDefault,
            barLb: gym.barLb,
            platesLb: gym.platesLb.filter { $0 > 0 },
            dumbbells: Dumbbells(
                minLb: gym.dumbbellMinLb, maxLb: max(gym.dumbbellMinLb, gym.dumbbellMaxLb),
                stepLb: max(0.5, gym.dumbbellStepLb)),
            machineStepLb: max(0.5, gym.machineStepLb),
            equipment: gym.equipmentRaw.sorted(),
            ownEquipment: gym.ownEquipment,
            removedExercises: gym.removedExercises
        )
    }
}
