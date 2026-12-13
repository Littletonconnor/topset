import Contracts
import Foundation
import SwiftData
import Training

/// The typed side of the generated `Gym`: what the screens and plate math read.
extension Gym {
    /// A new gym of one kind, with that kind's usual equipment in `unit`.
    public convenience init(
        name: String, kind: GymType, isDefault: Bool, unit: WeightUnit = .pounds, at date: Date = .now
    ) {
        self.init(id: GymID().rawValue)
        self.name = name
        self.isDefault = isDefault
        let standard = unit.standardGym
        barLb = standard.barLb
        platesLb = standard.platesLb
        dumbbellMinLb = standard.dumbbells.minLb
        dumbbellMaxLb = kind == .home ? standard.dumbbells.maxLb / 2 : standard.dumbbells.maxLb
        dumbbellStepLb = standard.dumbbells.stepLb
        machineStepLb = standard.machineStepLb
        equipmentRaw = kind.equipment.map(\.rawValue)
        createdAt = date
    }

    public var equipment: Set<GymEquipment> {
        get { Set(equipmentRaw.compactMap(GymEquipment.init(rawValue:))) }
        set { equipmentRaw = newValue.map(\.rawValue).sorted() }
    }

    /// Commercial when it has cables or machines, else Home: what the gym's
    /// row in Units and equipment says.
    public var kind: GymType {
        equipment.isDisjoint(with: [.cable, .machine]) ? .home : .commercial
    }

    /// Moves the gym to the nearest usual equipment in `unit`: a 45 lb bar
    /// becomes a 20 kg bar, 45 lb plates 20 kg plates. Plates that map to the
    /// same size are kept once.
    public func convert(to unit: WeightUnit) {
        let standard = unit.standardGym
        barLb = unit.nearest(barLb, in: unit.bars)
        platesLb = Array(Set(platesLb.map { unit.nearest($0, in: unit.plates) })).sorted(by: >)
        let steps = unit.dumbbellSteps
        dumbbellStepLb = unit.nearest(dumbbellStepLb, in: steps)
        dumbbellMinLb = rounded(dumbbellMinLb, to: dumbbellStepLb)
        dumbbellMaxLb = max(dumbbellMinLb, rounded(dumbbellMaxLb, to: dumbbellStepLb))
        machineStepLb = unit.nearest(machineStepLb, in: [standard.machineStepLb, unit.toPounds(5)])
    }

    /// `pounds` on the grid of `step` from zero: 100 lb dumbbells in 2 kg
    /// steps become 46 kg.
    private func rounded(_ pounds: Double, to step: Double) -> Double {
        guard step > 0 else { return pounds }
        return max(step, (pounds / step).rounded() * step)
    }

    /// What the load math needs.
    public var input: GymInput {
        GymInput(
            barLb: barLb,
            platesLb: platesLb,
            dumbbells: .init(minLb: dumbbellMinLb, maxLb: max(dumbbellMinLb, dumbbellMaxLb), stepLb: dumbbellStepLb),
            machineStepLb: machineStepLb
        )
    }
}

/// The kind of gym, which sets its starting equipment.
public enum GymType: String, CaseIterable, Sendable {
    case commercial
    case home

    public var title: String {
        switch self {
        case .commercial: "Commercial gym"
        case .home: "Home gym"
        }
    }

    /// "Commercial", "Home".
    public var shortTitle: String {
        switch self {
        case .commercial: String(localized: "Commercial")
        case .home: String(localized: "Home")
        }
    }

    var equipment: [GymEquipment] {
        switch self {
        case .commercial: GymEquipment.allCases
        case .home: [.barbell, .squatRack, .bench, .dumbbell, .pullupBar]
        }
    }
}
