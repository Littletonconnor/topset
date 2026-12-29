import Observation
import Synchronization

/// The unit a lifter reads and types loads in. Topset stores pounds at full
/// precision and converts only for people, so 100 kg is kept as 220.462… lb and
/// reads back as 100 kg.
public enum WeightUnit: String, Codable, CaseIterable, Sendable {
    case pounds = "lb"
    case kilograms = "kg"

    /// Exact by definition: 1 lb = 0.45359237 kg.
    public static let kilogramsPerPound = 0.453_592_37

    /// The unit every screen shows right now. Views that read it redraw when it changes.
    public static var current: WeightUnit { WeightUnitSetting.shared.unit }

    /// What a person reads after a number: "lb" or "kg".
    public var symbol: String { rawValue }

    /// A pound value in this unit.
    public func fromPounds(_ pounds: Double) -> Double {
        self == .pounds ? pounds : pounds * Self.kilogramsPerPound
    }

    /// A value in this unit, in pounds.
    public func toPounds(_ value: Double) -> Double {
        self == .pounds ? value : value / Self.kilogramsPerPound
    }

    /// A quarter of this unit, in pounds: the grid plate math works on, so
    /// 1.25 lb and 1.25 kg plates both stay exact.
    public var quarterInPounds: Double { toPounds(0.25) }
}

/// Where the app keeps the lifter's unit for every screen to read. Observable,
/// so a SwiftUI view whose body formatted a load redraws when the unit changes.
public final class WeightUnitSetting: Observable, Sendable {
    public static let shared = WeightUnitSetting()

    init() {}

    private let registrar = ObservationRegistrar()
    private let storage = Mutex(WeightUnit.pounds)

    public var unit: WeightUnit {
        get {
            registrar.access(self, keyPath: \.unit)
            return storage.withLock { $0 }
        }
        set {
            guard newValue != storage.withLock({ $0 }) else { return }
            registrar.withMutation(of: self, keyPath: \.unit) {
                storage.withLock { $0 = newValue }
            }
        }
    }
}

/// A load's number in the lifter's unit, the way Topset writes numbers: 185 →
/// "185", 102.5 → "102.5", 61.25 → "61.25". A load entered in pounds reads to
/// the nearest half kilogram in kilograms, like plates: 215 lb → "97.5", not
/// "97.52". `whole` rounds to a whole number, for estimates such as e1RM.
public func loadText(_ pounds: Double, unit: WeightUnit = .current, whole: Bool = false) -> String {
    let value = unit.fromPounds(pounds)
    if whole { return decimalText(roundHalfUp(value)) }
    if unit == .kilograms, enteredInPounds(pounds, kilograms: value) {
        return decimalText(roundHalfUp(value * 2) / 2)
    }
    return decimalText(value)
}

/// A load typed in pounds: on the quarter-pound grid, and not a kilogram value
/// to the hundredth, which is how a load typed in kilograms is kept.
func enteredInPounds(_ pounds: Double, kilograms: Double) -> Bool {
    onGrid(pounds, per: 4) && !onGrid(kilograms, per: 100)
}

private func onGrid(_ value: Double, per steps: Double) -> Bool {
    abs(value * steps - (value * steps).rounded()) < 1e-6
}

/// A load with its unit: "185 lb", "100 kg".
public func loadLabel(_ pounds: Double, unit: WeightUnit = .current, whole: Bool = false) -> String {
    "\(loadText(pounds, unit: unit, whole: whole)) \(unit.symbol)"
}

/// How far apart two loads are, with the unit. After a switch to kilograms one was typed in pounds and the other in
/// kilograms, so 295 lb to 145 kg is 11.19 kg: it reads to the nearest half, like the loads do.
public func gapLabel(_ pounds: Double, unit: WeightUnit = .current) -> String {
    let value = unit.fromPounds(pounds)
    guard unit == .kilograms, !onGrid(value, per: 100) else { return loadLabel(pounds, unit: unit) }
    // Never "0 kg": a change that is there reads as the least there is.
    return "\(decimalText(max(roundHalfUp(abs(value) * 2) / 2, 0.5))) \(unit.symbol)"
}

/// A number the lifter typed in their unit, in pounds. Nil for anything that
/// isn't a number. Accepts a comma as the decimal mark.
public func typedLoad(_ text: String, unit: WeightUnit = .current) -> Double? {
    let cleaned = String(text.filter { $0 != " " }.map { $0 == "," ? "." : $0 })
    guard let value = Double(cleaned), value.isFinite else { return nil }
    return unit.toPounds(value)
}

/// The equipment a gym usually has in each unit, in pounds, so lists and
/// defaults read as round numbers in the lifter's unit: a 20 kg bar is
/// 44.0924… lb, shown as 20 kg.
extension WeightUnit {
    /// Bars to choose from, heaviest first.
    public var bars: [Double] { inPounds(self == .pounds ? [45, 35, 33, 25, 15] : [20, 15, 10]) }

    /// Plate sizes a gym may own in pairs, heaviest first.
    public var plates: [Double] {
        inPounds(self == .pounds ? [45, 35, 25, 10, 5, 2.5] : [25, 20, 15, 10, 5, 2.5, 1.25])
    }

    /// The number on a plate of `pounds`: 20, not 19.999.
    public func stamped(_ pounds: Double) -> Double { (fromPounds(pounds) * 100).rounded() / 100 }

    /// Dumbbell rack steps to choose from.
    public var dumbbellSteps: [Double] { inPounds(self == .pounds ? [2.5, 5, 10] : [1, 2, 2.5, 5]) }

    /// "Next weight up" steps to choose from in Settings.
    public var loadSteps: [Double] { inPounds(self == .pounds ? [1.25, 2.5, 5, 10] : [0.5, 1, 1.25, 2.5, 5]) }

    /// The usual commercial gym: bar, plates, dumbbells and machine step.
    public var standardGym: GymInput {
        let values: (bar: Double, dumbbells: (Double, Double, Double), machine: Double) =
            self == .pounds ? (45, (5, 100, 5), 5) : (20, (2, 50, 2), 2.5)
        return GymInput(
            barLb: toPounds(values.bar),
            platesLb: plates,
            dumbbells: GymInput.Dumbbells(
                minLb: toPounds(values.dumbbells.0), maxLb: toPounds(values.dumbbells.1),
                stepLb: toPounds(values.dumbbells.2)),
            machineStepLb: toPounds(values.machine))
    }

    /// "Next weight up" by loading type for a new lifter.
    public var standardSteps: LoadSteps {
        self == .pounds
            ? LoadSteps(barbell: 5, dumbbell: 5, machine: 5, cable: 5)
            : LoadSteps(barbell: toPounds(2.5), dumbbell: toPounds(2), machine: toPounds(2.5), cable: toPounds(2.5))
    }

    /// "Next weight up" worked out from a gym: two of its smallest plates on a
    /// bar, its dumbbell step, its machine step, never under the usual step
    /// and always one of the Settings choices. A gym whose smallest plate is
    /// 5 lb gets 10 lb barbell steps; one with 2.5 lb plates gets 5 lb.
    public func steps(for gym: GymInput) -> LoadSteps {
        let usual = standardSteps
        let plate = gym.platesLb.filter { $0 > 0 }.min().map { $0 * 2 } ?? usual.barbell
        let machine = step(gym.machineStepLb, usual: usual.machine)
        return LoadSteps(
            barbell: step(plate, usual: usual.barbell),
            dumbbell: step(gym.dumbbells.stepLb, usual: usual.dumbbell),
            machine: machine, cable: machine)
    }

    /// The usual step, or the smallest Settings step that covers what the gym needs.
    private func step(_ needed: Double, usual: Double) -> Double {
        guard needed > usual + 1e-6 else { return usual }
        return loadSteps.first { $0 >= needed - 1e-6 } ?? loadSteps.last ?? needed
    }

    /// The value in `choices` (all in pounds) that reads closest to `pounds`
    /// once both are in this unit: how a gym's 45 lb bar becomes a 20 kg bar.
    public func nearest(_ pounds: Double, in choices: [Double]) -> Double {
        choices.min { abs($0 - pounds) < abs($1 - pounds) } ?? pounds
    }

    private func inPounds(_ values: [Double]) -> [Double] { values.map(toPounds) }
}
