import Contracts
import Foundation
import SwiftData
import Training

/// What a finished week asks about body weight, when it has something to say.
public enum WeightAsk: Hashable, Sendable {
    /// The lifter weighs in, and has never said which way they want it to go.
    case offer
    /// The twelve weeks are over.
    case done(WeightTrailRead)

    /// Weigh-ins in two weeks that show a lifter is watching their weight.
    private static let habit = 3

    public static func read(
        _ context: ModelContext, defaults: UserDefaults = .standard, at date: Date = .now
    ) -> WeightAsk? {
        guard let read = WeightTrailRead.current(in: context, defaults: defaults, at: date) else {
            guard !defaults.bool(forKey: WeightGoal.offeredKey) else { return nil }
            let since = date.addingTimeInterval(-14 * 86_400)
            return BodyQuery.weighIns(since: since, before: date, in: context).count >= habit ? .offer : nil
        }
        return read.goal.isDone(at: date) ? .done(read) : nil
    }

    /// Opened once, the offer leaves the week and stays on Body.
    public static func markOffered(defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: WeightGoal.offeredKey) else { return }
        defaults.set(true, forKey: WeightGoal.offeredKey)
        defaults.set(Date.now.timeIntervalSince1970, forKey: WeightGoal.changedAtKey)
    }
}
