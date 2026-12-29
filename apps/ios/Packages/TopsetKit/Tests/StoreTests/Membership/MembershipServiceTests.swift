import Contracts
import Foundation
import StoreKit
import SwiftData
import SwiftUI
import Testing

@testable import Store

@MainActor
@Suite("Membership")
struct MembershipServiceTests {
    private let container: ModelContainer
    private let defaults: UserDefaults
    private let switches: FeatureSwitches

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "membership-\(UUID().uuidString)"))
        switches = FeatureSwitches(defaults)
        switches.take(FeatureListRecord(features: ["paywall"]))
    }

    private func service(_ shop: FakeShop, signedIn: Bool = false) -> MembershipService {
        let account = Profile.Account(
            email: signedIn ? "sam@example.com" : nil, appleUserID: nil, athleteID: signedIn ? AthleteID() : nil)
        _ = Profile(context: container.mainContext).create(name: "Sam", account: account)
        return MembershipService(
            sync: SyncService(container: container), shop: shop, switches: switches, defaults: defaults)
    }

    private func owned(_ state: MembershipRecord.State, days: Double) -> OwnedMembership {
        OwnedMembership(
            standing: .init(state: state, plan: .yearly, until: .now.addingTimeInterval(days * 86_400)),
            proof: .init(transaction: "a.b.c", renewal: nil))
    }

    @Test("a new lifter is shown the page, and never while payment is off")
    func asked() async {
        let service = service(FakeShop())
        #expect(service.isUndecided && !service.isOffered)
        await service.refresh()
        #expect(service.isOffered)
        switches.take(FeatureListRecord(features: []))
        #expect(!service.isAsked && !service.isUndecided && !service.isOffered)
        await service.refresh()
        #expect(!service.isOffered)
    }

    @Test("with no prices to show, offline or before the App Store sells it, they train")
    func noPrices() async {
        let service = service(FakeShop(sells: []))
        await service.refresh()
        #expect(!service.isOffered)
    }

    @Test("with an account and no answer from the server, they train")
    func serverSilent() async {
        let service = service(FakeShop(), signedIn: true)
        await service.refresh()
        #expect(!service.isOffered)
    }

    @Test("a running subscription opens Topset, and one that ended doesn't")
    func subscription() async {
        let running = service(FakeShop(has: owned(.free, days: 3)))
        await running.refresh()
        #expect(!running.isOffered)
        #expect(running.standing.state == .free)
        let over = MembershipService(
            sync: SyncService(container: container), shop: FakeShop(has: owned(.ended, days: -1)),
            switches: switches, defaults: defaults)
        await over.refresh()
        #expect(over.isOffered)
        #expect(over.standing.state == .ended)
    }

    @Test("restoring says whether it found one")
    func restore() async {
        let none = service(FakeShop())
        #expect(await none.restore() == false)
        let found = MembershipService(
            sync: SyncService(container: container), shop: FakeShop(has: owned(.paying, days: 90)),
            switches: switches, defaults: defaults)
        #expect(await found.restore())
    }

    @Test("signing out leaves nothing for the next lifter")
    func forget() async {
        let service = service(FakeShop(has: owned(.paying, days: 90)))
        await service.refresh()
        service.forget()
        #expect(service.standing == MembershipRecord(state: .none))
        #expect(defaults.data(forKey: "membership.memory") == nil)
    }
}

/// An App Store with one lifter's subscription in it, or nothing.
private struct FakeShop: MembershipShop {
    var sells = [PlanPrice(plan: .yearly, price: "$24.99", perMonth: "$2.08", freeDays: 7)]
    var has: OwnedMembership?

    func prices() async -> [PlanPrice] { sells }
    func owned() async -> OwnedMembership? { has }
    @MainActor
    func subscribe(to plan: MembershipRecord.Plan, account: UUID?, with purchase: PurchaseAction) async
        -> SubscribeOutcome
    { .cancelled }
    func restore() async -> Bool { true }
    func watch(_ changed: @Sendable () async -> Void) async {}
}
