// A gym as one lift meets it, ported from packages/training/src/liftGym.ts.
// The gym's own bar is its straight bar; an EZ bar, a trap bar or a landmine
// starts from a weight of its own. A plate-loaded machine goes up a pair of
// plates at a time, and a stack by the steps the lifter's own sets on it show.
// Fixture: lift-gym.json.

/// What a lift is loaded with, from the catalog.
public struct LiftKit: Hashable, Sendable {
    public var equipment: [String]
    public var loadingType: LoadingType
    public var tracking: Tracking

    public init(equipment: [String], loadingType: LoadingType, tracking: Tracking) {
        self.equipment = equipment
        self.loadingType = loadingType
        self.tracking = tracking
    }

    /// Takes plates on both sides, not a pin.
    var isPlateLoaded: Bool {
        !Set(equipment).isDisjoint(with: ["plate_loaded_machine", "smith_machine", "sled"])
    }

    /// Whether the lift moves a pin in a stack, so its own sets can show the
    /// stack's steps. An assisted lift's number is help, not weight.
    public var hasStack: Bool {
        (loadingType == .machine || loadingType == .cable) && tracking != .assistedReps && !isPlateLoaded
    }

    /// What each kind of bar usually weighs empty, in a pound gym and a
    /// kilogram one. Makers differ, so it never holds a load up.
    private static let bars: [String: (pounds: Double, kilograms: Double)] = [
        "ez_bar": (25, 10),
        "axle_bar": (25, 10),
        "swiss_bar": (45, 20),
        "trap_bar": (55, 25),
        "log_bar": (50, 25),
        "safety_squat_bar": (65, 30),
        "cambered_bar": (65, 30),
        "carry_frame": (65, 30),
        "yoke": (185, 85),
    ]

    /// The usual weight of the lift's bar in a gym of this unit; nil on the gym's own straight bar.
    func barLb(_ unit: WeightUnit) -> Double? {
        guard let bar = equipment.lazy.compactMap({ Self.bars[$0] }).first else { return nil }
        return unit == .pounds ? bar.pounds : unit.toPounds(bar.kilograms)
    }
}

extension GymInput {
    /// The gym with the bar, or the steps, this lift is loaded with. `stack` is what `WeightStack.read` gave for it.
    public func forLift(_ lift: LiftKit, stack: WeightStack? = nil) -> GymInput {
        var own = self
        switch lift.loadingType {
        case .machine, .cable:
            if lift.isPlateLoaded {
                own.machineStepLb = smallestPairLb
            } else if let stack, lift.hasStack {
                own.machineStepLb = stack.stepLb
                own.machineBaseLb = stack.baseLb
            }
        case .barbell:
            if lift.equipment.contains("landmine") {
                own.barLb = 0
                own.barIs = .oneEnd
            } else if let bar = lift.barLb(quarterLb == 0.25 ? .pounds : .kilograms) {
                own.barLb = bar
                own.barIs = .usual
            }
        case .dumbbell, .bodyweight, .time: break
        }
        return own
    }

    /// The least a bar goes up by: a pair of the smallest plates, or one of them on a landmine.
    var smallestPairLb: Double {
        (barIs == .oneEnd ? 1 : 2) * (platesLb.filter { $0 > 0 }.min() ?? 2.5)
    }
}
