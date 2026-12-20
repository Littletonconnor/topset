/// How a prescription's sets are done (rest-pause, myo-reps, drop sets) and how
/// a set with mini sets or drops reads: "50 × 12+4+3 @ 9", "60 × 9 ↓ 45 × 6".
/// Ported from packages/training/src/setStyle.ts; runs its fixture.
public struct SetStyle: Hashable, Sendable {
    public enum Kind: String, Codable, Hashable, Sendable {
        case restPause = "rest_pause"
        case myoReps = "myo_reps"
        case drop
    }

    /// The prescription fields a set style reads; `scheme` is the wire name.
    public struct Input: Codable, Hashable, Sendable {
        public var scheme: String
        public var miniSets: Int?
        public var pauseS: Int?
        public var dropPct: Int?

        public init(scheme: String, miniSets: Int? = nil, pauseS: Int? = nil, dropPct: Int? = nil) {
            self.scheme = scheme
            self.miniSets = miniSets
            self.pauseS = pauseS
            self.dropPct = dropPct
        }
    }

    /// Myo-reps stop once a mini set comes in under this many reps.
    public static let myoLastReps = 3

    public var kind: Kind
    /// Minis or drops after each set; nil: myo-reps go on until one comes in under `myoLastReps`.
    public var minis: Int?
    /// Seconds between a set's parts; 0 for drops.
    public var pauseSeconds: Int
    /// How much lighter each drop is.
    public var dropPct: Int?

    /// The style a prescription asks for, or nil for straight sets and top + back-offs.
    public init?(_ input: Input) {
        switch Kind(rawValue: input.scheme) {
        case .restPause: self.init(kind: .restPause, minis: input.miniSets ?? 2, pause: input.pauseS ?? 15, drop: nil)
        case .myoReps: self.init(kind: .myoReps, minis: input.miniSets, pause: input.pauseS ?? 5, drop: nil)
        case .drop: self.init(kind: .drop, minis: input.miniSets ?? 2, pause: 0, drop: input.dropPct ?? 20)
        case nil: return nil
        }
    }

    private init(kind: Kind, minis: Int?, pause: Int, drop: Int?) {
        self.kind = kind
        self.minis = minis
        pauseSeconds = pause
        dropPct = drop
    }

    /// "rest-pause ×2", "myo-reps", "drop set ×2": a prescription line's style part.
    public var text: String {
        let times = minis.map { " ×\($0)" } ?? ""
        switch kind {
        case .restPause: return "rest-pause\(times)"
        case .myoReps: return "myo-reps"
        case .drop: return "drop set\(times)"
        }
    }

    /// The part a mini or drop logs as.
    public var partType: SetType { kind == .drop ? .drop : .mini }

    /// Whether the set's next part is due, given the reps of the parts logged so far.
    public func wantsAnotherPart(_ partReps: [Int]) -> Bool {
        if let minis { return partReps.count < minis }
        guard let last = partReps.last else { return true }
        return last >= Self.myoLastReps
    }

    /// Non-warm-up sets as one line, each set with its minis or drops:
    /// "50 × 12+4+3 @ 9, 60 × 9 ↓ 45 × 6 ↓ 35 × 4 @ 10".
    public static func partsLine(_ sets: [SetInput], unit: WeightUnit = .current) -> String {
        var groups: [(head: SetInput, parts: [SetInput])] = []
        for set in sets {
            if set.type.isPart, !groups.isEmpty {
                groups[groups.count - 1].parts.append(set)
            } else if set.type != .warmup {
                groups.append((set, []))
            }
        }
        return groups.map { groupText($0.head, $0.parts, unit: unit) }.joined(separator: ", ")
    }

    /// One set and the parts after it.
    public static func groupText(_ head: SetInput, _ parts: [SetInput], unit: WeightUnit = .current) -> String {
        guard !parts.isEmpty else {
            return HouseText.set(loadLb: head.loadLb, reps: head.reps, rpe: head.rpe, unit: unit)
        }
        let all = [head] + parts
        let effort = all.last { $0.rpe != nil }?.rpe.map { " @ \(decimalText($0))" } ?? ""
        if parts.allSatisfy({ $0.type == .mini && $0.loadLb == head.loadLb }) {
            let load = head.loadLb.map { "\(HouseText.load($0, unit: unit)) " } ?? ""
            return "\(load)× \(all.map { String($0.reps ?? 0) }.joined(separator: "+"))\(effort)"
        }
        let steps = all.map { HouseText.set(loadLb: $0.loadLb, reps: $0.reps, rpe: nil, unit: unit) }
        return steps.joined(separator: " ↓ ") + effort
    }
}
