import Foundation
import Training

extension ProgramBook {
    /// What taking the coach's fix came to.
    public enum TakenFix: Sendable {
        case taken
        /// Taken, but iOS won't let Topset send its reminder.
        case muted
        /// The program has changed since, so the fix no longer fits it.
        case outdated
    }

    /// Makes the coach's change, and for an earlier bedtime sets its reminder, once iOS allows it.
    public func takeAndRemind(
        _ advice: CoachAdvice, from review: WeeklyCheckIn, permissions: SystemPermissions
    ) async -> TakenFix {
        guard take(advice, from: review) else { return .outdated }
        guard case .sleepEarlier(let bedtime) = advice.fix.step else { return .taken }
        return await BedReminder.turnOn(bedtime, in: context, permissions: permissions) ? .taken : .muted
    }
}
