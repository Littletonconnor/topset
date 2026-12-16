import Contracts
import Foundation
import SwiftData
import Testing
import Training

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

    @Test("signing in to an account that has a profile takes the account's, not this phone's")
    func accountWins() throws {
        // Keep both containers alive: a context whose container is gone crashes the test.
        let serverContainer = try TopsetStore.makeContainer(inMemory: true)
        let server = Profile(context: serverContainer.mainContext)
        let record = AthleteProfileRecord(
            athlete: server.create(name: "Connor", account: .none, goal: .muscle, experience: .advanced))
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let profile = Profile(context: context)
        let athlete = profile.create(name: "Sam", account: .none, goal: .strength, experience: .new)
        let phoneID = athlete.id
        let account = AthleteID()
        profile.restore(
            ReturningLifter(profile: record, settings: nil, gyms: []),
            account: .init(email: nil, appleUserID: "apple", athleteID: account), signIn: .apple)
        #expect(profile.current() === athlete)
        #expect(athlete.id == account.rawValue)
        #expect(athlete.displayName == "Connor")
        #expect(athlete.experience == .advanced)
        #expect(athlete.hasAccount)
        let keys = try context.fetch(FetchDescriptor<OutboxEntry>()).map(\.key)
        #expect(!keys.contains("put_profile:\(phoneID)"))
    }
}
