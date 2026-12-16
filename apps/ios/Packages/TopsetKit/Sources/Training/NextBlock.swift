// The block check-in, ported from packages/training/src/blockReview.ts: at a
// block's end, the next block's purpose and the program changes it proposes,
// each with its reason. Loads and reps already move every session; these are
// the changes that wait for the lifter's OK. Every change carries the edits
// that apply it to the program, so one switch covers one change.

public struct NextBlock: Decodable, Hashable, Sendable {
    /// A program edit, shaped like the API's `update_prescription` and `swap_exercise` ops.
    public enum Edit: Decodable, Hashable, Sendable {
        case updatePrescription(slotKey: String, sets: Int?, reps: Bounds?, rpe: Bounds?)
        case swapExercise(slotKey: String, exerciseId: String)

        private enum Keys: String, CodingKey { case op, slotKey, set, exerciseId }
        private struct Fields: Decodable { var sets: Int?, reps: Bounds?, rpe: Bounds? }

        public init(from decoder: any Decoder) throws {
            let box = try decoder.container(keyedBy: Keys.self)
            let slotKey = try box.decode(String.self, forKey: .slotKey)
            if try box.decode(String.self, forKey: .op) == "swap_exercise" {
                self = .swapExercise(slotKey: slotKey, exerciseId: try box.decode(String.self, forKey: .exerciseId))
            } else {
                let set = try box.decode(Fields.self, forKey: .set)
                self = .updatePrescription(slotKey: slotKey, sets: set.sets, reps: set.reps, rpe: set.rpe)
            }
        }
    }

    public struct Change: Decodable, Hashable, Sendable {
        public enum Kind: Hashable, Sendable {
            /// Weekly hard sets for a muscle group.
            case sets(group: MuscleGroup, from: Double, to: Double)
            case reps(slotKey: String, from: Bounds?, to: Bounds)
            /// `toId` is nil until a swap candidate is picked.
            case swap(slotKey: String, fromId: String, toId: String?, startLoadLb: Double?)
        }

        /// Stable: "sets:chest", "reps:<slot>", "swap:<slot>".
        public var id: String
        public var kind: Kind
        public var reason: String
        public var edits: [Edit]

        public init(id: String, kind: Kind, reason: String, edits: [Edit]) {
            self.id = id
            self.kind = kind
            self.reason = reason
            self.edits = edits
        }

        private enum Keys: String, CodingKey {
            case id, kind, group, from, to, slotKey, fromId, toId, startLoadLb, reason, edits
        }

        public init(from decoder: any Decoder) throws {
            let box = try decoder.container(keyedBy: Keys.self)
            id = try box.decode(String.self, forKey: .id)
            reason = try box.decode(String.self, forKey: .reason)
            edits = try box.decode([Edit].self, forKey: .edits)
            switch try box.decode(String.self, forKey: .kind) {
            case "sets":
                kind = .sets(
                    group: try box.decode(MuscleGroup.self, forKey: .group),
                    from: try box.decode(Double.self, forKey: .from), to: try box.decode(Double.self, forKey: .to))
            case "reps":
                kind = .reps(
                    slotKey: try box.decode(String.self, forKey: .slotKey),
                    from: try box.decodeIfPresent(Bounds.self, forKey: .from),
                    to: try box.decode(Bounds.self, forKey: .to))
            default:
                kind = .swap(
                    slotKey: try box.decode(String.self, forKey: .slotKey),
                    fromId: try box.decode(String.self, forKey: .fromId),
                    toId: try box.decodeIfPresent(String.self, forKey: .toId),
                    startLoadLb: try box.decodeIfPresent(Double.self, forKey: .startLoadLb))
            }
        }
    }

    public var purpose: BlockPurpose
    public var weeks: Int
    public var changes: [Change]
    /// Groups with lifts in the program whose sets stay as they are.
    public var kept: [MuscleGroup]

    public init(purpose: BlockPurpose, weeks: Int, changes: [Change], kept: [MuscleGroup]) {
        self.purpose = purpose
        self.weeks = weeks
        self.changes = changes
        self.kept = kept
    }
}
