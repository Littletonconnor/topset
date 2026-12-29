import Contracts
import Foundation
import StoreKit
import SwiftUI

/// The real App Store, through StoreKit 2.
struct AppStoreShop: MembershipShop {
    static let products: [MembershipRecord.Plan: String] = [
        .yearly: "app.topset.Topset.yearly", .monthly: "app.topset.Topset.monthly",
    ]

    static func plan(of productID: String) -> MembershipRecord.Plan? {
        products.first { $0.value == productID }?.key
    }

    func prices() async -> [PlanPrice] {
        var prices: [PlanPrice] = []
        for product in await products() {
            guard let plan = Self.plan(of: product.id) else { continue }
            var freeDays: Int?
            if let subscription = product.subscription, let offer = subscription.introductoryOffer,
                offer.paymentMode == .freeTrial, await subscription.isEligibleForIntroOffer
            {
                freeDays = Self.days(offer.period).map { $0 * offer.periodCount }
            }
            let perMonth = plan == .yearly ? (product.price / 12).formatted(product.priceFormatStyle) : nil
            prices.append(
                PlanPrice(plan: plan, price: product.displayPrice, perMonth: perMonth, freeDays: freeDays))
        }
        return prices
    }

    /// The newest subscription, running or over, that Apple signed for this phone.
    func owned() async -> OwnedMembership? {
        var newest: (signed: String, transaction: StoreKit.Transaction)?
        for id in Self.products.values {
            guard let result = await StoreKit.Transaction.latest(for: id), case .verified(let transaction) = result
            else {
                continue
            }
            let ends = transaction.expirationDate ?? .distantPast
            if ends > newest?.transaction.expirationDate ?? .distantPast {
                newest = (result.jwsRepresentation, transaction)
            }
        }
        guard let newest, let plan = Self.plan(of: newest.transaction.productID) else { return nil }
        let renewal = await newest.transaction.subscriptionStatus?.renewalInfo
        var facts = MembershipFacts(plan: plan, ends: newest.transaction.expirationDate ?? .distantPast)
        facts.isFree = newest.transaction.offer?.paymentMode == .freeTrial
        facts.refunded = newest.transaction.revocationDate
        if case .verified(let info) = renewal {
            facts.renews = info.willAutoRenew
            facts.graceEnds = info.gracePeriodExpirationDate
        }
        return OwnedMembership(
            standing: facts.standing(at: .now),
            proof: MembershipProofRecord(transaction: newest.signed, renewal: renewal?.jwsRepresentation))
    }

    @MainActor
    func subscribe(to plan: MembershipRecord.Plan, account: UUID?, with purchase: PurchaseAction) async
        -> SubscribeOutcome
    {
        guard let product = await products().first(where: { Self.plan(of: $0.id) == plan }) else { return .failed }
        do {
            // Names the account to Apple, so a renewal finds its lifter even before the phone has sent it.
            let options: Set<Product.PurchaseOption> = account.map { [.appAccountToken($0)] } ?? []
            switch try await purchase(product, options: options) {
            case .success(.verified(let transaction)):
                await transaction.finish()
                return .subscribed
            case .success(.unverified): return .failed
            case .userCancelled: return .cancelled
            case .pending: return .waiting
            @unknown default: return .failed
            }
        } catch StoreKitError.userCancelled {
            return .cancelled
        } catch {
            Diagnostics.report(error, area: "membership.subscribe")
            return .failed
        }
    }

    func restore() async -> Bool {
        do {
            try await AppStore.sync()
            return true
        } catch StoreKitError.userCancelled {
            return false
        } catch {
            Diagnostics.report(error, area: "membership.restore")
            return false
        }
    }

    func watch(_ changed: @Sendable () async -> Void) async {
        for await result in StoreKit.Transaction.updates {
            if case .verified(let transaction) = result { await transaction.finish() }
            await changed()
        }
    }

    private func products() async -> [Product] {
        do {
            return try await Product.products(for: Array(Self.products.values))
        } catch StoreKitError.networkError {
            return []
        } catch {
            Diagnostics.report(error, area: "membership.prices")
            return []
        }
    }

    private static func days(_ period: Product.SubscriptionPeriod) -> Int? {
        switch period.unit {
        case .day: period.value
        case .week: period.value * 7
        case .month: period.value * 30
        case .year: period.value * 365
        @unknown default: nil
        }
    }
}
