// Sets per muscle at a block's end, ported from
// packages/training/src/blockVolume.ts. A muscle whose lifts climbed keeps its
// sets; one that went flat gets 2 more a week, or 2 fewer when it also got
// harder at the same weights, always inside its band. Flat is under a quarter
// of the lift's prior pace, so a slow but real climb counts for any lifter.

/// Keep, add or remove sets for one muscle, from its lifts' signals.
public enum MuscleAnswer: String, Codable, Hashable, Sendable {
    case keep, add, remove
}

enum BlockVolume {
    /// Under this share of the prior pace, a muscle's lifts are flat.
    static let flatShare = 0.25
    /// A muscle's weekly sets move this many at a time.
    static let step = 2.0
    /// At most this many sets of one muscle in a session, and in a slot.
    static let sessionMaxSets = 10

    typealias Answer = MuscleAnswer

    struct Change {
        var group: MuscleGroup
        var answer: Answer
        var from: Double
        var to: Double
        var edits: [NextBlock.Edit]
    }

    /// Keep, add or remove for one muscle from its lifts' signals; keep under 3 sessions.
    static func answer(_ signals: [LiftSignals]) -> Answer {
        let read = signals.filter { $0.ratio != nil }
        guard !read.isEmpty, Pace.median(read.compactMap(\.ratio)) < flatShare else { return .keep }
        return read.contains(where: \.tired) ? .remove : .add
    }

    /// One set at a time, each to the slot moved least so far, then fewest
    /// sets when adding and most when removing.
    static func spread(_ slots: [ReviewSlot], _ group: MuscleGroup, wanted: Int) -> [NextBlock.Edit] {
        let sign = wanted > 0 ? 1 : -1
        let own = slots.filter { $0.group == group }
        var days: [String: Int] = [:]
        for slot in own { days[slot.dayKey, default: 0] += slot.sets }
        var sets = Dictionary(uniqueKeysWithValues: own.map { ($0.slotKey, $0.sets) })
        for _ in 0..<abs(wanted) {
            let open = own.filter { slot in
                let now = sets[slot.slotKey] ?? slot.sets
                return sign > 0 ? now < sessionMaxSets && (days[slot.dayKey] ?? 0) < sessionMaxSets : now > 1
            }
            let pick = open.enumerated().min { lhs, rhs in
                let (left, right) = (lhs.element, rhs.element)
                let (nowL, nowR) = (sets[left.slotKey] ?? left.sets, sets[right.slotKey] ?? right.sets)
                let (movedL, movedR) = (abs(nowL - left.sets), abs(nowR - right.sets))
                if movedL != movedR { return movedL < movedR }
                if nowL != nowR { return sign * (nowL - nowR) < 0 }
                return lhs.offset < rhs.offset
            }?.element
            guard let pick else { break }
            sets[pick.slotKey, default: pick.sets] += sign
            days[pick.dayKey, default: 0] += sign
        }
        return own.compactMap { slot in
            let now = sets[slot.slotKey] ?? slot.sets
            return now == slot.sets ? nil : .updatePrescription(slotKey: slot.slotKey, sets: now, reps: nil, rpe: nil)
        }
    }

    /// How many sets the answer moves the muscle, inside its band; 0 for none.
    static func wanted(_ answer: Answer, from: Double, group: MuscleGroup) -> Int {
        guard let band = PeriodVolume.groupTargets[group] else { return 0 }
        switch answer {
        case .add: return Int(max(0, min(step, (band.max - from).rounded(.down))))
        case .remove: return -Int(max(0, min(step, (from - band.min).rounded(.down))))
        case .keep: return 0
        }
    }

    /// The sets changes for every muscle with lifts in the program, in MuscleGroup order.
    static func changes(
        _ slots: [ReviewSlot], signals: [String: LiftSignals], weekly: [MuscleGroup: Double]
    ) -> [Change] {
        MuscleGroup.allCases.compactMap { group in
            let own = slots.filter { $0.group == group }
            guard !own.isEmpty else { return nil }
            let answer = answer(own.compactMap { signals[$0.slotKey] })
            let from = weekly[group] ?? Double(own.reduce(0) { $0 + $1.sets })
            let wanted = wanted(answer, from: from, group: group)
            let edits = wanted == 0 ? [] : spread(slots, group, wanted: wanted)
            let moved = edits.reduce(0) { sum, edit in
                guard case .updatePrescription(let key, let sets?, _, _) = edit else { return sum }
                return sum + sets - (own.first { $0.slotKey == key }?.sets ?? 0)
            }
            guard moved != 0, answer != .keep else { return nil }
            return Change(group: group, answer: answer, from: from, to: from + Double(moved), edits: edits)
        }
    }
}
