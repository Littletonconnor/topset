extension HistoryFile {
    /// Loads that exist in only one unit. Pound and kilogram logs share most
    /// round numbers (45, 135, 225 and 102.5 are ordinary in both), so only
    /// loads a pound gym can't make count: a .25 or .75 fraction, which needs
    /// 1.25 kg plates, and an even whole number under 60 that isn't a multiple
    /// of 5, the 2 kg steps of metric dumbbells (14, 18, 22).
    struct LoadEvidence: Sendable {
        private(set) var weighted = 0
        private(set) var kilogramOnly = 0

        /// Below this many weighted sets a file is too short to judge.
        static let minimumSets = 30
        /// The share of loads that must be kilogram-only.
        static let minimumShare = 0.1

        mutating func add(_ load: Double) {
            weighted += 1
            if Self.isKilogramOnly(load) { kilogramOnly += 1 }
        }

        static func isKilogramOnly(_ load: Double) -> Bool {
            let quarters = (load * 4).rounded()
            guard abs(quarters - load * 4) < 0.001 else { return false }
            let fraction = Int(quarters) % 4
            if fraction == 1 || fraction == 3 { return true }
            guard fraction == 0 else { return false }
            let whole = Int(load)
            return whole < 60 && whole % 2 == 0 && whole % 5 != 0
        }

        /// Kilograms when the file is long enough and the evidence wide enough;
        /// nil means the loads don't say, never that they are pounds.
        var unit: Unit? {
            guard weighted >= Self.minimumSets else { return nil }
            return Double(kilogramOnly) / Double(weighted) >= Self.minimumShare ? .kilograms : nil
        }
    }
}
