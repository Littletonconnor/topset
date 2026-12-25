import Foundation

extension AdjustOp: Codable {
    enum CodingKeys: String, CodingKey {
        case op, pct, delta, to, sets
        case fromDay = "from_day"
        case slotKey = "slot_key"
        case loadLb = "load_lb"
        case exerciseID = "exercise_id"
    }

    private enum Op: String, Codable {
        case scaleLoad = "scale_load"
        case changeSets = "change_sets"
        case setLoad = "set_load"
        case swapExercise = "swap_exercise"
        case skipExercise = "skip_exercise"
        case skipDay = "skip_day"
        case moveDay = "move_day"
        case addFromDay = "add_from_day"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Op.self, forKey: .op) {
        case .scaleLoad:
            self = .scaleLoad(
                slotKey: try container.decodeIfPresent(String.self, forKey: .slotKey),
                pct: try container.decode(Int.self, forKey: .pct))
        case .changeSets:
            self = .changeSets(
                slotKey: try container.decodeIfPresent(String.self, forKey: .slotKey),
                delta: try container.decode(Int.self, forKey: .delta))
        case .setLoad:
            self = .setLoad(
                slotKey: try container.decode(String.self, forKey: .slotKey),
                loadLb: try container.decode(Double.self, forKey: .loadLb))
        case .swapExercise:
            self = .swapExercise(
                slotKey: try container.decode(String.self, forKey: .slotKey),
                exerciseID: try container.decode(String.self, forKey: .exerciseID))
        case .skipExercise:
            self = .skipExercise(slotKey: try container.decode(String.self, forKey: .slotKey))
        case .skipDay:
            self = .skipDay
        case .moveDay:
            self = .moveDay(to: try container.decode(String.self, forKey: .to))
        case .addFromDay:
            self = .addFromDay(
                dayKey: try container.decode(String.self, forKey: .fromDay),
                slotKey: try container.decode(String.self, forKey: .slotKey),
                sets: try container.decode(Int.self, forKey: .sets))
        }
    }

    /// A slot key left out means every exercise, so it is omitted rather than written as null.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .scaleLoad(let slotKey, let pct):
            try container.encode(Op.scaleLoad, forKey: .op)
            try container.encodeIfPresent(slotKey, forKey: .slotKey)
            try container.encode(pct, forKey: .pct)
        case .changeSets(let slotKey, let delta):
            try container.encode(Op.changeSets, forKey: .op)
            try container.encodeIfPresent(slotKey, forKey: .slotKey)
            try container.encode(delta, forKey: .delta)
        case .setLoad(let slotKey, let loadLb):
            try container.encode(Op.setLoad, forKey: .op)
            try container.encode(slotKey, forKey: .slotKey)
            try container.encode(loadLb, forKey: .loadLb)
        case .swapExercise(let slotKey, let exerciseID):
            try container.encode(Op.swapExercise, forKey: .op)
            try container.encode(slotKey, forKey: .slotKey)
            try container.encode(exerciseID, forKey: .exerciseID)
        case .skipExercise(let slotKey):
            try container.encode(Op.skipExercise, forKey: .op)
            try container.encode(slotKey, forKey: .slotKey)
        case .skipDay:
            try container.encode(Op.skipDay, forKey: .op)
        case .moveDay(let to):
            try container.encode(Op.moveDay, forKey: .op)
            try container.encode(to, forKey: .to)
        case .addFromDay(let dayKey, let slotKey, let sets):
            try container.encode(Op.addFromDay, forKey: .op)
            try container.encode(dayKey, forKey: .fromDay)
            try container.encode(slotKey, forKey: .slotKey)
            try container.encode(sets, forKey: .sets)
        }
    }
}
