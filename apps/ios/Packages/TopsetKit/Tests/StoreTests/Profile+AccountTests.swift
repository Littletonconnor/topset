import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Profile account")
struct ProfileAccountTests {
    @Test("starting without an account keeps training on this iPhone; signing in takes the account's id")
    func withoutAccount() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let profile = Profile(context: context)
        let athlete = profile.create(name: "Sam", account: .none, goal: .strength, experience: .new)
        #expect(athlete.signIn == .device)
        #expect(!athlete.hasAccount)
        let account = AthleteID()
        profile.signedIn(athlete, account: .init(email: "sam@icloud.com", appleUserID: nil, athleteID: account))
        #expect(athlete.signIn == .email)
        #expect(athlete.email == "sam@icloud.com")
        #expect(athlete.id == account.rawValue)
        #expect(profile.current() === athlete)
        let keys = try context.fetch(FetchDescriptor<OutboxEntry>()).map(\.key)
        #expect(keys.filter { $0.hasPrefix("put_profile:") } == ["put_profile:\(account.rawValue)"])
    }
}
