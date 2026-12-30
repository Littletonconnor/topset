// Time and distance: how a set's seconds and metres are read and written,
// ported from packages/training/src/measures.ts. Distance is stored in metres
// and shown in the unit the exercise's equipment uses, in the lifter's system:
// yards or metres for carries, miles or kilometres for runs and bikes, metres
// for rowers. Time reads as m:ss.

/// Catalog `distance_unit`: which scale an exercise's distance is shown on.
public enum DistanceUnit: String, Codable, Sendable, CaseIterable {
    /// Carries and sprints: yards, or metres for a kilogram lifter.
    case short
    /// Runs, bikes and rucks: miles, or kilometres for a kilogram lifter.
    case long
    /// Rowers, ski ergs and swims: metres for everyone.
    case metres
}

/// The unit a distance is shown in.
public enum DistanceSymbol: String, Sendable {
    case yards = "yd"
    case metres = "m"
    case miles = "mi"
    case kilometres = "km"

    public static let metresPerYard = 0.9144
    public static let metresPerMile = 1609.344

    /// How many metres one of this unit is.
    public var metres: Double {
        switch self {
        case .yards: Self.metresPerYard
        case .metres: 1
        case .miles: Self.metresPerMile
        case .kilometres: 1000
        }
    }

    /// Miles and kilometres read to the hundredth; yards and metres whole.
    var hasHundredths: Bool { self == .miles || self == .kilometres }
}

extension DistanceUnit {
    /// The unit a distance shows in on this scale, for the lifter's weight unit.
    public func symbol(unit: WeightUnit = .current) -> DistanceSymbol {
        switch self {
        case .metres: .metres
        case .short: unit == .pounds ? .yards : .metres
        case .long: unit == .pounds ? .miles : .kilometres
        }
    }

    /// Metres in the shown unit, rounded as a person reads it: whole yards and
    /// metres, hundredths of a mile or kilometre.
    public func value(ofMetres metres: Double, unit: WeightUnit = .current) -> Double {
        let symbol = symbol(unit: unit)
        let value = metres / symbol.metres
        return symbol.hasHundredths ? roundHalfUp(value * 100) / 100 : roundHalfUp(value)
    }

    /// A typed value in the shown unit, as metres.
    public func metres(fromValue value: Double, unit: WeightUnit = .current) -> Double {
        value * symbol(unit: unit).metres
    }

    /// "40 yd", "1.6 mi", "2,000 m".
    public func text(_ metres: Double, unit: WeightUnit = .current) -> String {
        "\(groupedText(value(ofMetres: metres, unit: unit))) \(symbol(unit: unit).rawValue)"
    }

    /// "40–60 yd", or "1 mi" with no more to aim for.
    public func text(from low: Double, to high: Double?, unit: WeightUnit = .current) -> String {
        guard let high, high > low else { return text(low, unit: unit) }
        return "\(groupedText(value(ofMetres: low, unit: unit)))–\(text(high, unit: unit))"
    }
}

/// A number with thousands grouped, the way en-US writes it: 2000 → "2,000", 1.6 → "1.6".
func groupedText(_ value: Double) -> String {
    let text = decimalText(value)
    let negative = text.hasPrefix("-")
    let unsigned = negative ? String(text.dropFirst()) : text
    let parts = unsigned.split(separator: ".", maxSplits: 1)
    let whole = Array(parts.first ?? "")
    var grouped = ""
    for (index, digit) in whole.enumerated() {
        if index > 0, (whole.count - index) % 3 == 0 { grouped.append(",") }
        grouped.append(digit)
    }
    let fraction = parts.count > 1 ? ".\(parts[1])" : ""
    return (negative ? "-" : "") + grouped + fraction
}

/// Seconds as m:ss, or h:mm:ss from an hour: 45 → "0:45", 90 → "1:30", 3600 → "1:00:00".
public func timeText(_ seconds: Double) -> String {
    let whole = Int(max(0, roundHalfUp(seconds)))
    let hours = whole / 3600
    let minutes = (whole % 3600) / 60
    let secs = twoDigits(whole % 60)
    return hours > 0 ? "\(hours):\(twoDigits(minutes)):\(secs)" : "\(minutes):\(secs)"
}

/// A length of time in words, to the minute: "49 min", "2 h 34 min", "3 h".
public func lengthText(_ seconds: Double) -> String {
    let minutes = Int(roundHalfUp(max(0, seconds) / 60))
    let (hours, rest) = (minutes / 60, minutes % 60)
    if hours == 0 { return "\(minutes) min" }
    return rest == 0 ? "\(hours) h" : "\(hours) h \(rest) min"
}

private func twoDigits(_ value: Int) -> String {
    value < 10 ? "0\(value)" : String(value)
}

/// A piece of cardio, for its pace.
public struct Piece: Hashable, Sendable {
    public var metres: Double
    public var seconds: Double
    public var scale: DistanceUnit

    public init(metres: Double, seconds: Double, scale: DistanceUnit) {
        self.metres = metres
        self.seconds = seconds
        self.scale = scale
    }

    /// Pace: per 500 m on the metres scale (rowers), else per mile or km.
    /// "1:58 /500 m". Nil without both a distance and a time.
    public func paceText(unit: WeightUnit = .current) -> String? {
        guard metres > 0, seconds > 0 else { return nil }
        if scale == .metres { return "\(timeText(seconds / metres * 500)) /500 m" }
        let symbol: DistanceSymbol = unit == .pounds ? .miles : .kilometres
        return "\(timeText(seconds / metres * symbol.metres)) /\(symbol.rawValue)"
    }
}

extension Tracking {
    /// True for the types that record time.
    public var hasTime: Bool { self == .time || self == .weightTime || self == .distanceTime }

    /// True for the types that record distance.
    public var hasDistance: Bool { self == .weightDistance || self == .distanceTime }

    /// True for the types a HIIT workout can do for a time instead: 40 seconds of goblet squats or of a carry.
    public var canGoForTime: Bool {
        switch self {
        case .weightReps, .reps, .assistedReps, .weightDistance: true
        case .time, .weightTime, .distanceTime: false
        }
    }

    /// True for the types measured in time or distance rather than reps.
    public var isMeasured: Bool { hasTime || hasDistance }
}

extension SetInput {
    /// The seconds a set held. A timed set logged before duration had its own
    /// field holds them in `reps`; it is read the same way.
    public func seconds(for tracking: Tracking) -> Double? {
        guard tracking.hasTime else { return nil }
        if let durationS { return durationS }
        return tracking == .distanceTime ? nil : reps.map(Double.init)
    }
}

/// How to write a measured set: the exercise's tracking and distance scale, and the load formatter.
public struct SetWords: Sendable {
    public var tracking: Tracking
    public var scale: DistanceUnit
    public var loadText: @Sendable (Double) -> String

    public init(tracking: Tracking, scale: DistanceUnit, loadText: @escaping @Sendable (Double) -> String) {
        self.tracking = tracking
        self.scale = scale
        self.loadText = loadText
    }

    /// One set as a person reads it, for types measured in time or distance;
    /// nil for rep-based types.
    public func text(_ set: SetInput) -> String? {
        let seconds = set.seconds(for: tracking)
        let metres = set.distanceM
        switch tracking {
        case .time:
            return seconds.map(timeText)
        case .weightTime:
            return seconds.map { withLoad(set, timeText($0)) }
        case .weightDistance:
            return metres.map { withLoad(set, scale.text($0)) }
        case .distanceTime:
            return cardioText(metres, seconds)
        case .weightReps, .reps, .assistedReps:
            return nil
        }
    }

    private func withLoad(_ set: SetInput, _ what: String) -> String {
        set.loadLb.map { "\(loadText($0)) × \(what)" } ?? what
    }

    private func cardioText(_ metres: Double?, _ seconds: Double?) -> String? {
        guard let metres else { return seconds.map(timeText) }
        guard let seconds else { return scale.text(metres) }
        return "\(scale.text(metres)) in \(timeText(seconds))"
    }
}
