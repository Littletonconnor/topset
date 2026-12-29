import Contracts
import Foundation
import StoreKit
import SwiftUI

/// What a plan costs, in the lifter's own currency, as Apple writes it.
public struct PlanPrice: Equatable, Sendable {
    public let plan: MembershipRecord.Plan
    /// "$24.99"
    public let price: String
    /// "$2.08", for the yearly plan.
    public let perMonth: String?
    /// Days free before the first charge, when Apple still offers them to this lifter.
    public let freeDays: Int?

    public init(plan: MembershipRecord.Plan, price: String, perMonth: String? = nil, freeDays: Int? = nil) {
        self.plan = plan
        self.price = price
        self.perMonth = perMonth
        self.freeDays = freeDays
    }
}

/// The newest subscription on this phone's Apple Account.
struct OwnedMembership: Sendable {
    let standing: MembershipRecord
    let proof: MembershipProofRecord
}

/// How asking to subscribe went.
public enum SubscribeOutcome: Equatable, Sendable {
    case subscribed
    /// They closed Apple's sheet.
    case cancelled
    /// Someone else has to say yes first, such as a parent.
    case waiting
    case failed
}

/// The App Store as the membership needs it, so tests run without one.
protocol MembershipShop: Sendable {
    /// Every plan's price. Empty when the App Store can't be reached or sells none here.
    func prices() async -> [PlanPrice]
    func owned() async -> OwnedMembership?
    @MainActor
    func subscribe(to plan: MembershipRecord.Plan, account: UUID?, with purchase: PurchaseAction) async
        -> SubscribeOutcome
    /// Asks Apple again what this account has bought. False when it couldn't.
    func restore() async -> Bool
    /// Runs until cancelled, calling back after each renewal, code or refund.
    func watch(_ changed: @Sendable () async -> Void) async
}
