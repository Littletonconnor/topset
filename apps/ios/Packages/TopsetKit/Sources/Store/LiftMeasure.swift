import Foundation
import Training

/// What a lift's own number is: the weight on the bar, the help taken off it, reps, a time or a distance.
/// The words for it are the same on the lift's page, in History's list and on Today.
public enum LiftMeasure: Hashable, Sendable {
    case weight
    /// Weight hung on a bodyweight lift.
    case added
    /// Help taken off body weight: less of it is progress.
    case help
    /// Most reps in a set, where no weight is logged.
    case reps
    /// Percent the est. max moved from the range's first workout, for a friend whose weights are yet to show.
    /// It only places the dot: the page says it in words.
    case gain
    /// Seconds, for the day's longest hold.
    case hold
    /// The day's farthest piece, for a sprint or a sled, in the unit it is read in.
    case far(DistanceUnit)

    /// Weight when the latest full workout carried some, else reps; a hold's, carry's or sprint's own best.
    /// - Parameter bodyweight: a lift done with body weight, whose weight is what was added.
    public init(_ history: ExerciseHistory, bodyweight: Bool) {
        switch history.best {
        case .longestHold: self = .hold
        case .heaviestCarry: self = .weight
        case .farthest: self = .far(history.scale)
        case nil where history.isAssisted: self = .help
        case nil:
            let light = history.lightIDs
            let latest = history.sessions.first { session in
                !light.contains(session.id) && session.sets.contains { $0.type.isWork && ($0.reps ?? 0) > 0 }
            }
            let loaded = latest?.sets.contains { $0.type.isWork && ($0.loadLb ?? 0) > 0 } ?? false
            self = !loaded ? .reps : bodyweight ? .added : .weight
        }
    }

    /// Progress goes down.
    public var lessIsBetter: Bool { self == .help }

    public var title: String {
        switch self {
        case .weight: String(localized: "Weight")
        case .added: String(localized: "Added weight")
        case .help: String(localized: "Help")
        case .reps: String(localized: "Most reps")
        case .gain: String(localized: "Strength")
        case .hold: MeasureBest.longestHold.title
        case .far: MeasureBest.farthest.title
        }
    }

    /// "lb", "kg", "reps" or "rep"; nil for a friend's strength, which is in words, and a time.
    public func unit(_ value: Double) -> String? {
        switch self {
        case .weight, .added, .help: WeightUnit.current.symbol
        case .reps: value == 1 ? String(localized: "rep") : String(localized: "reps")
        case .far(let scale): scale.symbol().rawValue
        case .gain, .hold: nil
        }
    }

    /// "215", "Stronger" or "1:05".
    public func number(_ value: Double) -> String {
        switch self {
        case .weight, .added, .help, .reps, .far: decimalText(value)
        case .gain: Self.strengthText(value)
        case .hold: timeText(value)
        }
    }

    /// "60 lb" or "2 reps".
    public func text(_ value: Double) -> String {
        [number(value), unit(value)].compactMap { $0 }.joined(separator: " ")
    }

    /// "8 lb lower since Oct 28", in the words for what the number is.
    public func short(_ size: String, since: String) -> String {
        switch self {
        case .help: String(localized: "\(size) more \(since)")
        case .hold, .far: String(localized: "\(size) shorter \(since)")
        case .weight, .added, .reps, .gain: String(localized: "\(size) lower \(since)")
        }
    }

    public func beats(_ value: Double, _ other: Double) -> Bool {
        lessIsBetter ? value < other : value > other
    }

    /// The day's heaviest working weight, least help, most reps or longest hold, in the lifter's unit; nil when the
    /// day logged none.
    public func value(_ session: ExerciseHistory.Session, best: MeasureBest?) -> Double? {
        if best != nil {
            return session.measure.map { value in
                switch self {
                case .weight: Self.shown(value)
                case .far(let scale): scale.value(ofMetres: value)
                default: value
                }
            }
        }
        let work = session.sets.filter { $0.type.isWork && ($0.reps ?? 0) > 0 }
        guard !work.isEmpty else { return nil }
        switch self {
        case .weight: return work.compactMap(\.loadLb).max().flatMap { $0 > 0 ? Self.shown($0) : nil }
        case .added: return Self.shown(work.map { $0.loadLb ?? 0 }.max() ?? 0)
        case .help: return Self.shown(work.map { $0.loadLb ?? 0 }.min() ?? 0)
        case .reps: return work.compactMap(\.reps).max().map(Double.init)
        case .gain, .hold, .far: return nil
        }
    }

    /// "Stronger", "Same" or "Lower" for how far an est. max moved.
    public static func strengthText(_ moved: Double) -> String {
        if moved == 0 { return String(localized: "Same") }
        return moved > 0 ? String(localized: "Stronger") : String(localized: "Lower")
    }

    private static func shown(_ pounds: Double) -> Double {
        // As the app writes the weight, so 80 kg entered in pounds isn't 79.83.
        Double(loadText(pounds)) ?? WeightUnit.current.fromPounds(pounds)
    }
}
