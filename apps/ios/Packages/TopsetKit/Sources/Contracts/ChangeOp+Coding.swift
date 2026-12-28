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
        case miniSets = "mini_sets"
        case pauseSeconds = "pause_s"
        case dropPct = "drop_pct"
        case restSeconds = "rest_s"
        case stepLb = "step_lb"
        case bySet = "by_set"
        case byWeek = "by_week"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        superset = try container.decodePatch(String.self, forKey: .superset)
        sets = try container.decodeIfPresent(Int.self, forKey: .sets)
        reps = try container.decodePatch(WireRange.self, forKey: .reps)
        lastSet = try container.decodeIfPresent(Bool.self, forKey: .amrapLast).map {
            $0 ? .asManyAsPossible : .prescribed
        }
        target = try container.decodeIfPresent(LoadTarget.self, forKey: .target)
        rpe = try container.decodePatch(WireRange.self, forKey: .rpe)
        scheme = try container.decodeIfPresent(Prescription.Scheme.self, forKey: .scheme)
        backoffPct = try container.decodePatch(Int.self, forKey: .backoffPct)
        miniSets = try container.decodePatch(Int.self, forKey: .miniSets)
        pauseSeconds = try container.decodePatch(Int.self, forKey: .pauseSeconds)
        dropPct = try container.decodePatch(Int.self, forKey: .dropPct)
        restSeconds = try container.decodePatch(Int.self, forKey: .restSeconds)
        stepLb = try container.decodePatch(Double.self, forKey: .stepLb)
        progression = try container.decodePatch(PlanProgression.self, forKey: .progression)
        warmups = try container.decodeIfPresent(Prescription.Warmups.self, forKey: .warmups)
        note = try container.decodePatch(String.self, forKey: .note)
        bySet = try container.decodePatch([SetDose].self, forKey: .bySet).map { $0 ?? [] }
        byWeek = try container.decodePatch([WeekDose].self, forKey: .byWeek).map { $0 ?? [] }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodePatch(superset, forKey: .superset)
        try container.encodeIfPresent(sets, forKey: .sets)
        try container.encodePatch(reps, forKey: .reps)
        try container.encodeIfPresent(lastSet.map { $0 == .asManyAsPossible }, forKey: .amrapLast)
        try container.encodeIfPresent(target, forKey: .target)
        try container.encodePatch(rpe, forKey: .rpe)
        try container.encodeIfPresent(scheme, forKey: .scheme)
        try container.encodePatch(backoffPct, forKey: .backoffPct)
        try container.encodePatch(miniSets, forKey: .miniSets)
        try container.encodePatch(pauseSeconds, forKey: .pauseSeconds)
        try container.encodePatch(dropPct, forKey: .dropPct)
        try container.encodePatch(restSeconds, forKey: .restSeconds)
        try container.encodePatch(stepLb, forKey: .stepLb)
        try container.encodePatch(progression, forKey: .progression)
        try container.encodeIfPresent(warmups, forKey: .warmups)
        try container.encodePatch(note, forKey: .note)
        try container.encodePatch(bySet.map { $0.isEmpty ? nil : $0 }, forKey: .bySet)
        try container.encodePatch(byWeek.map { $0.isEmpty ? nil : $0 }, forKey: .byWeek)
    }
}

extension ChangeOp: Codable {
    enum CodingKeys: String, CodingKey {
        case op, name, weekday, prescription, day, deload, weeks, progression, schedule, set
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
        case setSchedule = "set_schedule"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Op.self, forKey: .op) {
        case .swapExercise:
            self = .swapExercise(
                slotKey: try container.decode(String.self, forKey: .slotKey),
                exerciseID: try container.decode(String.self, forKey: .exerciseID),
                with: try container.decodeIfPresent(PrescriptionPatch.self, forKey: .with)
            )
        case .updatePrescription:
            self = .updatePrescription(
                slotKey: try container.decode(String.self, forKey: .slotKey),
                set: try container.decode(PrescriptionPatch.self, forKey: .set)
            )
        case .addExercise:
            self = .addExercise(
                dayKey: try container.decode(String.self, forKey: .dayKey),
                afterSlotKey: try container.decodeIfPresent(String.self, forKey: .afterSlotKey),
                prescription: try container.decode(Prescription.self, forKey: .prescription)
            )
        case .removeExercise:
            self = .removeExercise(slotKey: try container.decode(String.self, forKey: .slotKey))
        case .reorder:
            self = .reorder(
                dayKey: try container.decode(String.self, forKey: .dayKey),
                slotKeys: try container.decode([String].self, forKey: .slotKeys)
            )
        case .updateDay:
            self = .updateDay(
                dayKey: try container.decode(String.self, forKey: .dayKey),
                name: try container.decodeIfPresent(String.self, forKey: .name),
                weekday: try container.decodePatch(Weekday.self, forKey: .weekday)
            )
        case .addDay:
            self = .addDay(try container.decode(ProgramDay.self, forKey: .day))
        case .removeDay:
            self = .removeDay(dayKey: try container.decode(String.self, forKey: .dayKey))
        case .setDeload:
            self = .setDeload(try container.decodeIfPresent(PlanDeload.self, forKey: .deload))
        case .setWeeks:
            self = .setWeeks(try container.decode(Int.self, forKey: .weeks))
        case .setProgression:
            self = .setProgression(try container.decode(PlanProgression.self, forKey: .progression))
        case .setSchedule:
            self = .setSchedule(try container.decode(PlanSchedule.self, forKey: .schedule))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .swapExercise(let slotKey, let exerciseID, let with):
            try container.encode(Op.swapExercise, forKey: .op)
            try container.encode(slotKey, forKey: .slotKey)
            try container.encode(exerciseID, forKey: .exerciseID)
            try container.encodeIfPresent(with, forKey: .with)
        case .updatePrescription(let slotKey, let set):
            try container.encode(Op.updatePrescription, forKey: .op)
            try container.encode(slotKey, forKey: .slotKey)
            try container.encode(set, forKey: .set)
        case .addExercise(let dayKey, let afterSlotKey, let prescription):
            try container.encode(Op.addExercise, forKey: .op)
            try container.encode(dayKey, forKey: .dayKey)
            try container.encode(afterSlotKey, forKey: .afterSlotKey)
            try container.encode(prescription, forKey: .prescription)
        case .removeExercise(let slotKey):
            try container.encode(Op.removeExercise, forKey: .op)
            try container.encode(slotKey, forKey: .slotKey)
        case .reorder(let dayKey, let slotKeys):
            try container.encode(Op.reorder, forKey: .op)
            try container.encode(dayKey, forKey: .dayKey)
            try container.encode(slotKeys, forKey: .slotKeys)
        case .updateDay(let dayKey, let name, let weekday):
            try container.encode(Op.updateDay, forKey: .op)
            try container.encode(dayKey, forKey: .dayKey)
            try container.encodeIfPresent(name, forKey: .name)
            try container.encodePatch(weekday, forKey: .weekday)
        case .addDay(let day):
            try container.encode(Op.addDay, forKey: .op)
            try container.encode(day, forKey: .day)
        case .removeDay(let dayKey):
            try container.encode(Op.removeDay, forKey: .op)
            try container.encode(dayKey, forKey: .dayKey)
        case .setDeload(let deload):
            try container.encode(Op.setDeload, forKey: .op)
            try container.encode(deload, forKey: .deload)
        case .setWeeks(let weeks):
            try container.encode(Op.setWeeks, forKey: .op)
            try container.encode(weeks, forKey: .weeks)
        case .setProgression(let progression):
            try container.encode(Op.setProgression, forKey: .op)
            try container.encode(progression, forKey: .progression)
        case .setSchedule(let schedule):
            try container.encode(Op.setSchedule, forKey: .op)
            try container.encode(schedule, forKey: .schedule)
        }
    }
}
