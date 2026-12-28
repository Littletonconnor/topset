import Contracts
import Foundation
import SwiftData
import Training

/// The typed side of the generated `Gym`: what the screens and plate math read.
extension Gym {
    /// What the lifter's gym is called until they name it.
    public static let usualName = String(localized: "My gym")

    /// A new gym of one kind, its bar, plates and dumbbells in `unit`. A
    /// commercial one starts with every piece of equipment on.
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

    /// Everything the gym has, as the catalog names it. What the equipment
    /// screen shows and changes, and what programs and swaps check. Setting it
    /// marks the list as picked, so it stands exactly as the lifter left it;
    /// until then it holds what setup's answers stand for, everything when all are on.
    public var kit: Set<String> {
        get { GymGear.full(equipmentRaw, items: EquipmentList.items) }
        set { equipmentRaw = newValue.union([GymGear.picked]).sorted() }
    }

    /// The part of the kit the gym's switches show. Setting it on a gym that
    /// has everything, or whose list was picked, changes only what goes with
    /// each answer that changed.
    public var equipment: Set<GymEquipment> {
        get { Set(equipmentRaw.compactMap(GymEquipment.init(rawValue:))) }
        set {
            let old = equipment
            guard newValue != old else { return }
            guard isPicked || hasEverything else {
                equipmentRaw = newValue.map(\.rawValue).sorted()
                return
            }
            kit = GymGear.changing(
                kit, adding: Set(newValue.subtracting(old).map(\.rawValue)),
                removing: Set(old.subtracting(newValue).map(\.rawValue)), items: EquipmentList.items)
        }
    }

    /// No cables and no machines, as in a garage.
    public var isAtHome: Bool { kit.isDisjoint(with: ["cable", "machine"]) }

    /// The lifter chose the list themselves.
    private var isPicked: Bool { equipmentRaw.contains(GymGear.picked) }

    /// Nothing turned off yet, as every gym starts.
    private var hasEverything: Bool { GymGear.isEverything(Set(equipmentRaw), items: EquipmentList.items) }

    /// Moves to the equipment of another kind of gym. A list the lifter
    /// picked keeps everything the new kind has no say in.
    func becomes(_ kind: GymType) {
        if isPicked {
            equipment = Set(kind.equipment)
        } else {
            equipmentRaw = kind.equipment.map(\.rawValue)
        }
    }

    /// The most own equipment one gym keeps, and the longest name, as the server allows.
    static let ownLimit = (count: 50, characters: 60)

    /// Adds equipment the list doesn't have. A blank name, or one already
    /// there in any case, changes nothing.
    public func addOwnEquipment(_ name: String) {
        let name = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.ownLimit.characters))
        let known = ownEquipment.contains { $0.localizedCaseInsensitiveCompare(name) == .orderedSame }
        guard !name.isEmpty, !known, ownEquipment.count < Self.ownLimit.count else { return }
        ownEquipment.append(name)
    }

    /// Every piece of equipment, for a lifter who has no gym yet.
    public static let commercialKit = GymGear.full(
        GymType.commercial.equipment.map(\.rawValue), items: EquipmentList.items)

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
        // A number half typed can read 0 or less until the field is left.
        let lightest = max(1, dumbbellMinLb)
        return GymInput(
            barLb: barLb,
            platesLb: platesLb,
            dumbbells: .init(minLb: lightest, maxLb: max(lightest, dumbbellMaxLb), stepLb: dumbbellStepLb),
            machineStepLb: machineStepLb
        )
    }
}

/// The kind of gym, which sets its starting equipment.
public enum GymType: String, CaseIterable, Sendable {
    case commercial
    case home

    var equipment: [GymEquipment] {
        switch self {
        case .commercial: GymEquipment.allCases
        case .home: [.barbell, .squatRack, .bench, .dumbbell, .pullupBar]
        }
    }
}
