// The number columns of a lift's set table, by what the exercise records:
// lb · Reps for a lift, Time for a plank, lb · Time for a weighted hold,
// lb · yd for a carry, m · Time for a rower piece, −lb · Reps for an
// assisted pull-up.

/// The one or two numbers a set row shows and the keypad types, in order.
public struct SetColumns: Hashable, Sendable {
    public enum Column: Hashable, Sendable {
        /// The weight: lifted, added to bodyweight ("+25") or the machine's help ("−40").
        case load(Sign)
        case reps
        /// Seconds, written m:ss.
        case time
        /// Metres, shown on the exercise's distance scale.
        case distance(DistanceUnit)
    }

    public enum Sign: Hashable, Sendable {
        case plain
        case added
        case assist
    }

    /// Left to right; one column takes both columns' room.
    public let columns: [Column]

    public init(_ columns: [Column]) {
        self.columns = columns
    }

    /// The columns for an exercise's tracking, logged in `loadMode`.
    public init(tracking: Tracking, loadMode: LoadMode, scale: DistanceUnit = .short) {
        let load: Column? =
            switch loadMode {
            case .weight: .load(tracking == .assistedReps ? .assist : .plain)
            case .added: .load(.added)
            case .repsOnly: nil
            }
        let measured: [Column] =
            switch tracking {
            case .weightReps, .reps, .assistedReps: [.reps]
            case .time, .weightTime: [.time]
            case .weightDistance: [.distance(scale)]
            case .distanceTime: [.distance(scale), .time]
            }
        // Cardio has no weight column; the rest lead with it when they log one.
        let leads = tracking == .distanceTime || tracking == .time ? nil : load
        columns = (leads.map { [$0] } ?? []) + measured
    }

    /// True when the set takes a weight.
    public var hasLoad: Bool { columns.contains { if case .load = $0 { true } else { false } } }

    /// True when the set records time, and so can run the hold timer.
    public var hasTime: Bool { columns.contains(.time) }

    /// The column's heading: "lb", "+lb", "−lb", "Reps", "Time", "yd".
    public func title(_ column: Column, unit: WeightUnit = .current) -> String {
        switch column {
        case .load(.plain): unit.symbol
        case .load(.added): "+\(unit.symbol)"
        case .load(.assist): "−\(unit.symbol)"
        case .reps: "Reps"
        case .time: "Time"
        case .distance(let scale): scale.symbol(unit: unit).rawValue
        }
    }

    /// The column's value for a set as the row shows it: "185", "+25", "−40",
    /// "8", "0:45", "40"; a dash when it is empty.
    public func text(_ column: Column, of set: SetInput, unit: WeightUnit = .current) -> String {
        switch column {
        case .load(let sign):
            guard let load = set.loadLb else { return "–" }
            switch sign {
            case .plain: return loadText(load, unit: unit)
            case .added: return load > 0 ? "+\(loadText(load, unit: unit))" : "–"
            case .assist: return "−\(loadText(load, unit: unit))"
            }
        case .reps:
            return set.reps.map(String.init) ?? "–"
        case .time:
            return setSeconds(set).map(timeText) ?? "–"
        case .distance(let scale):
            return set.distanceM.map { groupedText(scale.value(ofMetres: $0, unit: unit)) } ?? "–"
        }
    }

    /// A whole set in one line: "185 × 8", "0:45", "25 × 0:45", "70 × 40 yd",
    /// "500 m in 1:58", "−40 × 8". Effort is left to the caller.
    /// - Parameter namesUnit: write the weight's unit too, "185 lb × 8", for someone outside the app.
    public func figure(of set: SetInput, unit: WeightUnit = .current, namesUnit: Bool = false) -> String {
        let load = weightText(of: set, unit: unit).map { namesUnit ? "\($0) \(unit.symbol)" : $0 }
        var parts: [String] = []
        for column in columns {
            switch column {
            case .load: break
            case .reps:
                let reps = set.reps.map(String.init) ?? "–"
                parts.append(load == nil ? (set.reps == 1 ? "1 rep" : "\(reps) reps") : reps)
            case .time:
                parts.append(text(column, of: set, unit: unit))
            case .distance(let scale):
                parts.append(set.distanceM.map { scale.text($0, unit: unit) } ?? "–")
            }
        }
        let measured = parts.joined(separator: " in ")
        return load.map { "\($0) × \(measured)" } ?? measured
    }

    /// The set's weight alone, "185", "+25" or "−40"; nil when it has none.
    public func weightText(of set: SetInput, unit: WeightUnit = .current) -> String? {
        for case .load(let sign) in columns {
            let text = text(.load(sign), of: set, unit: unit)
            return text == "–" ? nil : text
        }
        return nil
    }

    /// True when the set holds everything it needs to log: its measure above
    /// zero, and a weight when the weight is required.
    /// Cardio needs a distance or a time; a treadmill run may log only one.
    public func isComplete(_ set: SetInput, needsWeight: Bool) -> Bool {
        let measures = columns.filter { if case .load = $0 { false } else { true } }
        let filled = measures.map { column in
            switch column {
            case .load: true
            case .reps: (set.reps ?? 0) > 0
            case .time: (setSeconds(set) ?? 0) > 0
            case .distance: (set.distanceM ?? 0) > 0
            }
        }
        let measured = isCardio ? filled.contains(true) : !filled.contains(false)
        return measured && (!needsWeight || !hasLoad || set.loadLb != nil)
    }

    /// The distance column's scale, if the set has one.
    public var distanceScale: DistanceUnit? {
        for case .distance(let scale) in columns { return scale }
        return nil
    }

    /// Distance and time together: a piece of cardio.
    public var isCardio: Bool { hasTime && hasDistance }

    /// True when the set records distance.
    public var hasDistance: Bool { columns.contains { if case .distance = $0 { true } else { false } } }

    /// The seconds a set held, from its own field or, on a set logged before
    /// it had one, from reps.
    private func setSeconds(_ set: SetInput) -> Double? {
        set.durationS ?? (columns.contains(.reps) || hasDistance ? nil : set.reps.map(Double.init))
    }
}
