import Foundation

// Coding for change ops, split out so ChangeOp.swift reads as a list of cases.

extension KeyedDecodingContainer {
    /// Absent → nil; present as null → .some(nil); present → .some(value).
    fileprivate func decodePatch<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T?? {
        guard contains(key) else { return nil }
        if try decodeNil(forKey: key) { return .some(nil) }
        return .some(try decode(type, forKey: key))
    }
}

extension KeyedEncodingContainer {
    fileprivate mutating func encodePatch<T: Encodable>(_ value: T??, forKey key: Key) throws {
        guard let value else { return }
        try encode(value, forKey: key)
    }
}

extension PrescriptionPatch: Codable {
    enum CodingKeys: String, CodingKey {
        case superset, sets, reps, target, rpe, scheme, progression, warmups, note
        case amrapLast = "amrap_last"
        case backoffPct = "backoff_pct"
        case restSeconds = "rest_s"
        case stepLb = "step_lb"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        superset = try container.decodePatch(String.self, forKey: .superset)
        sets = try container.decodeIfPresent(Int.self, forKey: .sets)
        reps = try container.decodePatch(WireRange.self, forKey: .reps)
        amrapLast = try container.decodeIfPresent(Bool.self, forKey: .amrapLast)
        target = try container.decodeIfPresent(LoadTarget.self, forKey: .target)
        rpe = try container.decodePatch(WireRange.self, forKey: .rpe)
        scheme = try container.decodeIfPresent(Prescription.Scheme.self, forKey: .scheme)
        backoffPct = try container.decodePatch(Int.self, forKey: .backoffPct)
        restSeconds = try container.decodePatch(Int.self, forKey: .restSeconds)
        stepLb = try container.decodePatch(Double.self, forKey: .stepLb)
        progression = try container.decodePatch(PlanProgression.self, forKey: .progression)
        warmups = try container.decodeIfPresent(Prescription.Warmups.self, forKey: .warmups)
        note = try container.decodePatch(String.self, forKey: .note)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodePatch(superset, forKey: .superset)
        try container.encodeIfPresent(sets, forKey: .sets)
        try container.encodePatch(reps, forKey: .reps)
        try container.encodeIfPresent(amrapLast, forKey: .amrapLast)
        try container.encodeIfPresent(target, forKey: .target)
        try container.encodePatch(rpe, forKey: .rpe)
        try container.encodeIfPresent(scheme, forKey: .scheme)
        try container.encodePatch(backoffPct, forKey: .backoffPct)
        try container.encodePatch(restSeconds, forKey: .restSeconds)
        try container.encodePatch(stepLb, forKey: .stepLb)
        try container.encodePatch(progression, forKey: .progression)
        try container.encodeIfPresent(warmups, forKey: .warmups)
        try container.encodePatch(note, forKey: .note)
    }
}

extension ChangeOp: Codable {
    enum CodingKeys: String, CodingKey {
        case op, name, weekday, prescription, day, deload, weeks, progression, set
        case slotKey = "slot_key"
        case exerciseID = "exercise_id"
        case with
        case dayKey = "day_key"
        case afterSlotKey = "after_slot_key"
        case slotKeys = "slot_keys"
    }

    private enum Op: String, Codable {
        case swapExercise = "swap_exercise"
        case updatePrescription = "update_prescription"
        case addExercise = "add_exercise"
        case removeExercise = "remove_exercise"
        case reorder
        case updateDay = "update_day"
        case addDay = "add_day"
        case removeDay = "remove_day"
        case setDeload = "set_deload"
        case setWeeks = "set_weeks"
        case setProgression = "set_progression"
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        switch try c.decode(Op.self, forKey: .op) {
        case .swapExercise:
            self = .swapExercise(
                slotKey: try c.decode(String.self, forKey: .slotKey),
                exerciseID: try c.decode(String.self, forKey: .exerciseID),
                with: try c.decodeIfPresent(PrescriptionPatch.self, forKey: .with)
            )
        case .updatePrescription:
            self = .updatePrescription(
                slotKey: try c.decode(String.self, forKey: .slotKey),
                set: try c.decode(PrescriptionPatch.self, forKey: .set)
            )
        case .addExercise:
            self = .addExercise(
                dayKey: try c.decode(String.self, forKey: .dayKey),
                afterSlotKey: try c.decodeIfPresent(String.self, forKey: .afterSlotKey),
                prescription: try c.decode(Prescription.self, forKey: .prescription)
            )
        case .removeExercise:
            self = .removeExercise(slotKey: try c.decode(String.self, forKey: .slotKey))
        case .reorder:
            self = .reorder(
                dayKey: try c.decode(String.self, forKey: .dayKey),
                slotKeys: try c.decode([String].self, forKey: .slotKeys)
            )
        case .updateDay:
            self = .updateDay(
                dayKey: try c.decode(String.self, forKey: .dayKey),
                name: try c.decodeIfPresent(String.self, forKey: .name),
                weekday: try c.decodePatch(Weekday.self, forKey: .weekday)
            )
        case .addDay:
            self = .addDay(try c.decode(ProgramDay.self, forKey: .day))
        case .removeDay:
            self = .removeDay(dayKey: try c.decode(String.self, forKey: .dayKey))
        case .setDeload:
            self = .setDeload(try c.decodeIfPresent(PlanDeload.self, forKey: .deload))
        case .setWeeks:
            self = .setWeeks(try c.decode(Int.self, forKey: .weeks))
        case .setProgression:
            self = .setProgression(try c.decode(PlanProgression.self, forKey: .progression))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .swapExercise(let slotKey, let exerciseID, let with):
            try c.encode(Op.swapExercise, forKey: .op)
            try c.encode(slotKey, forKey: .slotKey)
            try c.encode(exerciseID, forKey: .exerciseID)
            try c.encodeIfPresent(with, forKey: .with)
        case .updatePrescription(let slotKey, let set):
            try c.encode(Op.updatePrescription, forKey: .op)
            try c.encode(slotKey, forKey: .slotKey)
            try c.encode(set, forKey: .set)
        case .addExercise(let dayKey, let afterSlotKey, let prescription):
            try c.encode(Op.addExercise, forKey: .op)
            try c.encode(dayKey, forKey: .dayKey)
            try c.encode(afterSlotKey, forKey: .afterSlotKey)
            try c.encode(prescription, forKey: .prescription)
        case .removeExercise(let slotKey):
            try c.encode(Op.removeExercise, forKey: .op)
            try c.encode(slotKey, forKey: .slotKey)
        case .reorder(let dayKey, let slotKeys):
            try c.encode(Op.reorder, forKey: .op)
            try c.encode(dayKey, forKey: .dayKey)
            try c.encode(slotKeys, forKey: .slotKeys)
        case .updateDay(let dayKey, let name, let weekday):
            try c.encode(Op.updateDay, forKey: .op)
            try c.encode(dayKey, forKey: .dayKey)
            try c.encodeIfPresent(name, forKey: .name)
            try c.encodePatch(weekday, forKey: .weekday)
        case .addDay(let day):
            try c.encode(Op.addDay, forKey: .op)
            try c.encode(day, forKey: .day)
        case .removeDay(let dayKey):
            try c.encode(Op.removeDay, forKey: .op)
            try c.encode(dayKey, forKey: .dayKey)
        case .setDeload(let deload):
            try c.encode(Op.setDeload, forKey: .op)
            try c.encode(deload, forKey: .deload)
        case .setWeeks(let weeks):
            try c.encode(Op.setWeeks, forKey: .op)
            try c.encode(weeks, forKey: .weeks)
        case .setProgression(let progression):
            try c.encode(Op.setProgression, forKey: .op)
            try c.encode(progression, forKey: .progression)
        }
    }
}
