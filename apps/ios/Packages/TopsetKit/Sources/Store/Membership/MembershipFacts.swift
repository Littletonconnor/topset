import Contracts
import Foundation

/// What Apple signed about one subscription, and where that leaves the
/// lifter. The same rules as `standing` in apps/api/src/services/membership.ts.
struct MembershipFacts {
    let plan: MembershipRecord.Plan
    /// When the period paid for, or given free, is over.
    let ends: Date
    var isFree = false
    var renews = false
    /// How long Apple keeps trying a card that failed while they train on.
    var graceEnds: Date?
    var refunded: Date?

    func standing(at now: Date) -> MembershipRecord {
        if let refunded { return MembershipRecord(state: .ended, plan: plan, until: refunded) }
        if now < ends {
            return MembershipRecord(state: isFree ? .free : .paying, plan: plan, until: ends, renews: renews)
        }
        if let graceEnds, now < graceEnds {
            return MembershipRecord(state: .paymentFailed, plan: plan, until: graceEnds, renews: renews)
        }
        return MembershipRecord(state: .ended, plan: plan, until: ends)
    }
}
