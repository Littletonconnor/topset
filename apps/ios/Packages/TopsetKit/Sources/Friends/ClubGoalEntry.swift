import Training

/// The number typed on the club goal keypad: whole miles (kilometres on kilograms), up to 9,999.
/// The first key after a suggestion starts a new number, the way a calculator does.
struct ClubGoalEntry: Equatable {
    /// The most a goal can be, in the lifter's long unit.
    static let most = 9_999

    private(set) var value: Int
    /// True until a key is typed: a suggestion or the saved goal is showing.
    private(set) var fresh = true

    init(value: Int) {
        self.value = min(Self.most, max(0, value))
    }

    /// The goal in whole units from metres, rounded.
    init(metres: Double, unit: WeightUnit = .current) {
        self.init(value: Int((metres / DistanceUnit.long.symbol(unit: unit).metres).rounded()))
    }

    mutating func type(_ digit: Int) {
        let start = fresh ? 0 : value
        fresh = false
        let next = start * 10 + digit
        if next <= Self.most { value = next }
    }

    mutating func delete() {
        fresh = false
        value /= 10
    }

    /// Shows a suggestion: the next key starts over.
    mutating func pick(_ value: Int) {
        self = ClubGoalEntry(value: value)
    }

    /// The goal in metres for the server.
    func metres(unit: WeightUnit = .current) -> Double {
        Double(value) * DistanceUnit.long.symbol(unit: unit).metres
    }
}
