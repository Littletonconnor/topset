import Foundation

/// Whether the lifter is on a free period, paying, or neither, as GET
/// /v1/membership returns it: `Membership` in packages/schema/src/membership.ts.
public struct MembershipRecord: Codable, Hashable, Sendable {
    public enum Plan: String, Codable, CaseIterable, Hashable, Sendable {
        case yearly
        case monthly
    }

    public enum State: String, Codable, Hashable, Sendable {
        /// Never subscribed.
        case none
        /// In a free period: the first week, a code's, or free for as long as they like.
        case free
        case paying
        /// Apple couldn't charge them; they keep training until `until`.
        case paymentFailed = "payment_failed"
        /// The last period is over or was refunded.
        case ended
    }

    public var state: State
    public var plan: Plan?
    /// When this period ends, or ended. Nil with a free state: it has no end.
    public var until: Date?
    /// Whether Apple charges for the next period when this one ends.
    public var renews: Bool

    public init(state: State, plan: Plan? = nil, until: Date? = nil, renews: Bool = false) {
        self.state = state
        self.plan = plan
        self.until = until
        self.renews = renews
    }

    /// Whether training is open to the lifter at this moment.
    public func isOpen(at now: Date) -> Bool {
        switch state {
        case .none, .ended: false
        case .free, .paying, .paymentFailed: until.map { now < $0 } ?? (state == .free)
        }
    }
}

/// PUT /v1/membership: the subscription as StoreKit gave it, both parts still signed by Apple.
public struct MembershipProofRecord: Codable, Hashable, Sendable {
    public var transaction: String
    public var renewal: String?

    public init(transaction: String, renewal: String?) {
        self.transaction = transaction
        self.renewal = renewal
    }

    /// Keys are never dropped: a subscription with no renewal facts sends `"renewal": null`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(transaction, forKey: .transaction)
        try container.encode(renewal, forKey: .renewal)
    }
}
