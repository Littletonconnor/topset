import Contracts
import Foundation
import SwiftData
import Training

/// Twelve weeks of gaining, holding or losing weight, kept on this phone:
/// which way, when it started and from what weight.
public struct WeightGoal: Codable, Hashable, Sendable {
    public var direction: BodyDirection
    public var startedAt: Date
    /// The 7-day average when it started, in pounds.
    public var startLb: Double
    /// An advanced lifter gains muscle more slowly, so their fastest fine pace is lower.
    var advanced: Bool
    /// When the lifter last answered a pace that was off.
    var answeredAt: Date?
    /// They like the pace they are at, so it isn't asked about again.
    var isHappy = false

    public init(_ direction: BodyDirection, startLb: Double, advanced: Bool, at date: Date = .now) {
        self.direction = direction
        self.startLb = startLb
        self.advanced = advanced
        startedAt = date
    }

    static let key = "weight.goal"
    static let offeredKey = "weight.offered"
    /// Moves with every change, so Today knows to look again.
    public static let changedAtKey = "weight.changedAt"
    public static let weeks = 12
    /// Under this age, losing weight is never offered.
    private static let adult = 18
    /// Eating takes about two weeks to show on the scale, so an answer holds that long.
    private static let quiet: TimeInterval = 14 * 86_400

    public var target: BodyTarget { BodyTarget(direction, weightLb: startLb, advanced: advanced) }
    public var startedOn: String { LocalDate.string(for: startedAt) }
    /// The day of the flag.
    public var endsOn: Date { startedAt.addingTimeInterval(Double(Self.weeks * 7) * 86_400) }

    public func isDone(at date: Date = .now) -> Bool { date >= endsOn }

    /// Whether a pace that is off may be brought up again.
    func isQuiet(at date: Date) -> Bool {
        isHappy || (answeredAt.map { date.timeIntervalSince($0) < Self.quiet } ?? false)
    }

    /// The ways a lifter can choose. Only the birth year is known, so the year
    /// someone turns 18 still counts as under it.
    public static func choices(birthYear: Int?, at date: Date = .now) -> [BodyDirection] {
        let year = Calendar.iso.component(.year, from: date)
        let isMinor = birthYear.map { year - $0 <= adult } ?? false
        return isMinor ? [.gain, .hold] : [.gain, .hold, .lose]
    }

    // MARK: On this phone

    public static func read(_ defaults: UserDefaults = .standard) -> WeightGoal? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return Diagnostics.attempt { try JSONDecoder().decode(WeightGoal.self, from: data) }
    }

    /// The goal while its twelve weeks last.
    static func running(_ defaults: UserDefaults, at date: Date) -> WeightGoal? {
        read(defaults).flatMap { $0.isDone(at: date) ? nil : $0 }
    }

    func save(_ defaults: UserDefaults) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(self) }) else { return }
        defaults.set(data, forKey: Self.key)
        defaults.set(Date.now.timeIntervalSince1970, forKey: Self.changedAtKey)
    }

    static func end(_ defaults: UserDefaults) { defaults.removeObject(forKey: key) }

    /// Starts from the lifter's own average. Nil before a first weigh-in, or
    /// for a way this lifter isn't offered.
    @MainActor
    @discardableResult
    public static func start(
        _ direction: BodyDirection, in context: ModelContext, defaults: UserDefaults = .standard, at date: Date = .now
    ) -> WeightGoal? {
        let athlete = Profile(context: context).current()
        guard choices(birthYear: athlete?.birthYear, at: date).contains(direction),
            let weight = BodyQuery.trend(BodyQuery.weighIns(before: date, in: context))?.average7d
                ?? BodyQuery.bodyweight(in: context)
        else { return nil }
        let goal = WeightGoal(
            direction, startLb: weight, advanced: athlete?.experience == .advanced, at: date)
        goal.save(defaults)
        Diagnostics.note("weight goal started", area: "body", ["way": .name(direction.rawValue)])
        return goal
    }

    /// Keeps what the lifter said to a pace that was off.
    /// - Parameter isHappy: they like it as it is.
    public static func answer(isHappy: Bool, defaults: UserDefaults = .standard, at date: Date = .now) {
        guard var goal = read(defaults) else { return }
        goal.answeredAt = date
        goal.isHappy = isHappy
        goal.save(defaults)
        Diagnostics.note("weight pace answered", area: "body", ["happy": .bool(isHappy)])
    }
}
