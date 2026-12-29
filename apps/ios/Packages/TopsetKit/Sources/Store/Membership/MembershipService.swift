import Contracts
import Foundation
import Observation
import StoreKit
import SwiftData
import SwiftUI

/// Whether training is open to the lifter: the free week, a subscription, or
/// free access Topset gave them. Reads this phone's Apple Account and the
/// server, and remembers the last answer so a launch never waits for either.
///
/// The page asking them to subscribe shows only when Topset is sure: payment
/// is on for them, the server and the App Store both answered, and neither
/// has anything running. Offline, or with no prices to show, they train.
@MainActor
@Observable
public final class MembershipService {
    /// Payment is on for this lifter: the server's `paywall` switch, off for everyone until launch.
    public var isAsked: Bool { isStaged || switches.isOn(.paywall) }
    /// The page asking them to subscribe should show. It was up when Topset closed, it is there at once.
    public var isOffered: Bool { isAsked && offered }
    /// Payment is on, and nobody has asked yet whether this lifter pays: they just signed in.
    public var isUndecided: Bool { isAsked && !isStaged && stored == nil }
    /// Where the lifter stands: whichever of Apple and the server lets them train, else what ended.
    public private(set) var standing = MembershipRecord(state: .none)
    public private(set) var prices: [PlanPrice] = []
    private var offered = false

    @ObservationIgnored private let sync: SyncService
    @ObservationIgnored private let shop: any MembershipShop
    @ObservationIgnored private let switches: FeatureSwitches
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var owned: OwnedMembership?

    public convenience init(sync: SyncService) {
        self.init(sync: sync, shop: AppStoreShop(), switches: .shared, defaults: .standard)
    }

    init(sync: SyncService, shop: any MembershipShop, switches: FeatureSwitches, defaults: UserDefaults) {
        self.sync = sync
        self.shop = shop
        self.switches = switches
        self.defaults = defaults
        #if DEBUG
            if stage() { return }
        #endif
        standing = stored?.server ?? standing
        offered = stored?.offered == true
    }

    /// Reads Apple and the server again, and decides whether the page shows.
    public func refresh(now: Date = .now) async {
        guard isAsked, !isStaged else { return }
        owned = await shop.owned()
        let answer = await askServer()
        // Another phone's subscription, or free access, only the server knows of.
        let known = [owned?.standing, answer ?? memory?.server].compactMap { $0 }
        standing =
            known.first { $0.isOpen(at: now) } ?? known.first { $0.state == .ended } ?? MembershipRecord(state: .none)
        prices = await shop.prices()
        offered =
            !standing.isOpen(at: now) && !prices.isEmpty && (answer != nil || !hasAccount)
        if var kept = stored {
            kept.offered = offered
            stored = kept
        }
    }

    /// Signing out: the next lifter on this phone starts afresh.
    public func forget() {
        stored = nil
        owned = nil
        standing = MembershipRecord(state: .none)
        offered = false
    }

    /// Training only on this iPhone, the server has nothing to say about them.
    private var hasAccount: Bool {
        Profile(context: sync.container.mainContext).current()?.hasAccount == true
    }

    /// Opens Apple's sheet for a plan.
    public func subscribe(to plan: MembershipRecord.Plan, with purchase: PurchaseAction) async -> SubscribeOutcome {
        let outcome = await shop.subscribe(to: plan, account: await sync.accountUUID(), with: purchase)
        Diagnostics.note("subscribe finished", area: "membership", ["subscribed": .bool(outcome == .subscribed)])
        if outcome == .subscribed { await refresh() }
        return outcome
    }

    /// Finds a subscription this Apple Account already has. False when there is none running.
    public func restore() async -> Bool {
        guard await shop.restore() else { return false }
        await refresh()
        return standing.isOpen(at: .now)
    }

    /// Follows renewals, codes and refunds for as long as the calling task runs.
    public func follow() async {
        await shop.watch { [weak self] in await self?.refresh() }
    }

    /// What the plan costs, once prices are in.
    public func price(of plan: MembershipRecord.Plan?) -> PlanPrice? {
        prices.first { $0.plan == plan }
    }

    /// Sends what is new from Apple, or reads what the server has. Nil when it can't be reached.
    private func askServer() async -> MembershipRecord? {
        guard let athleteID = sync.configuration?.athleteID else { return nil }
        let proof = owned?.proof
        let sent = memory?.sent
        guard let answer = await sync.membership(sending: proof == sent ? nil : proof) else { return nil }
        stored = Memory(athleteID: athleteID.rawValue, server: answer, sent: proof ?? sent)
        return answer
    }
}

/// The last answer, kept on this phone for the lifter it is about.
extension MembershipService {
    struct Memory: Codable {
        let athleteID: String
        let server: MembershipRecord
        /// The proof the server has, so it goes up once.
        let sent: MembershipProofRecord?
        /// The page asking them to subscribe was up.
        var offered = false
    }

    /// The last answer, when it is about the lifter signed in now.
    private var memory: Memory? {
        stored.flatMap { $0.athleteID == sync.configuration?.athleteID.rawValue ? $0 : nil }
    }

    private var stored: Memory? {
        get {
            defaults.data(forKey: "membership.memory").flatMap { data in
                Diagnostics.attempt { try JSONDecoder().decode(Memory.self, from: data) }
            }
        }
        set {
            let data = newValue.flatMap { memory in Diagnostics.attempt { try JSONEncoder().encode(memory) } }
            defaults.set(data, forKey: "membership.memory")
        }
    }
}

/// Screens opened by name in a debug build, with no App Store to ask.
extension MembershipService {
    private var isStaged: Bool { ScreenTour.membership != nil }

    #if DEBUG
        private func stage() -> Bool {
            guard let staged = ScreenTour.membership else { return false }
            standing = staged
            offered = !staged.isOpen(at: .now)
            let freeDays = staged.state == .none ? 7 : nil
            prices = [
                PlanPrice(plan: .yearly, price: "$24.99", perMonth: "$2.08", freeDays: freeDays),
                PlanPrice(plan: .monthly, price: "$3.99", freeDays: freeDays),
            ]
            return true
        }
    #endif
}
