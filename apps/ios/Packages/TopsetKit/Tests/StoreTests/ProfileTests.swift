import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Profile")
struct ProfileTests {
    let container: ModelContainer
    let profile: Profile
    let athlete: Athlete

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        profile = Profile(context: container.mainContext)
        athlete = profile.create(
            name: "Connor", account: .init(email: nil, appleUserID: "apple"), goal: .strength, experience: .new)
    }

    @Test("a new athlete gets preferences, a commercial gym and setup from Your week")
    func create() throws {
        let preferences = try #require(athlete.preferences)
        #expect(preferences.progression == .double)
        #expect(preferences.rpePrompt == .working)
        #expect(athlete.gyms.count == 1)
        #expect(athlete.defaultGym?.equipment.count == GymEquipment.allCases.count)
        #expect(athlete.setupStep == .week)
    }

    @Test("finishing each step moves setup on, and the last one ends it")
    func steps() {
        for step in SetupStep.allCases {
            #expect(athlete.setupStep == step)
            profile.finish(step, for: athlete)
        }
        #expect(athlete.setupStep == nil)
        profile.replaySetup(for: athlete)
        #expect(athlete.setupStep == .week)
    }

    @Test("training both places keeps a commercial default and adds a home gym")
    func bothGyms() {
        profile.setGyms(commercial: true, home: true, for: athlete)
        profile.setGyms(commercial: true, home: true, for: athlete)
        #expect(athlete.gyms.count == 2)
        #expect(athlete.defaultGym?.name == GymType.commercial.title)
    }

    @Test("a home gym starts with a home gym's kit")
    func homeGym() {
        profile.setGyms(commercial: false, home: true, for: athlete)
        #expect(athlete.gyms.count == 1)
        #expect(athlete.defaultGym?.equipment.contains(.cable) == false)
        #expect(athlete.defaultGym?.equipment.contains(.barbell) == true)
    }

    @Test("the last gym can't be removed, and removing the default passes it on")
    func removeGym() throws {
        let only = try #require(athlete.defaultGym)
        profile.remove(only, from: athlete)
        #expect(athlete.gyms.count == 1)
        let garage = profile.addGym(named: "Garage", kind: .home, for: athlete)
        profile.remove(only, from: athlete)
        #expect(athlete.gyms.map(\.id) == [garage.id])
        #expect(garage.isDefault)
    }

    @Test("limits are added, replaced by id and removed")
    func limits() throws {
        var shoulder = try #require(TrainingLimit.parse("Left shoulder, no overhead pressing"))
        profile.save(shoulder, for: athlete)
        shoulder.note = "No pressing above the head"
        profile.save(shoulder, for: athlete)
        #expect(athlete.limits.map(\.note) == ["No pressing above the head"])
        profile.remove(shoulder, from: athlete)
        #expect(athlete.limits.isEmpty)
    }

    @Test("auto-accept is offered once and is off until accepted; disconnecting turns it off")
    func connections() {
        let claude = AIConnection(client: .claude)
        container.mainContext.insert(claude)
        #expect(!claude.autoAcceptSessionTweaks)
        profile.answerAutoAcceptOffer(true, for: claude)
        #expect(claude.offeredAutoAccept && claude.autoAcceptSessionTweaks)
        #expect(profile.connections().map(\.id) == [claude.id])
        profile.disconnect(claude)
        #expect(!claude.autoAcceptSessionTweaks)
        #expect(profile.connections().isEmpty)
    }

    private var queued: Set<String> {
        Set(((try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []).map(\.key))
    }

    @Test("the profile, settings and gyms are queued for the server when they change")
    func queuesProfile() throws {
        let preferences = profile.preferences(of: athlete)
        let gym = try #require(athlete.defaultGym)
        #expect(
            queued.isSuperset(of: ["put_profile:\(athlete.id)", "put_settings:\(preferences.id)", "put_gym:\(gym.id)"]))
        let home = profile.addGym(named: "Garage", kind: .home, for: athlete)
        profile.remove(home, from: athlete)
        #expect(queued.contains("delete_gym:\(home.id)"))
        #expect(!queued.contains("put_gym:\(home.id)"))
    }

    @Test("a connection's switches are queued, and Disconnect replaces them with a revoke")
    func queuesConnection() {
        let claude = AIConnection(client: .claude)
        container.mainContext.insert(claude)
        profile.answerAutoAcceptOffer(true, for: claude)
        #expect(queued.contains("put_connection:\(claude.id)"))
        profile.disconnect(claude)
        #expect(queued.contains("delete_connection:\(claude.id)"))
        #expect(!queued.contains("put_connection:\(claude.id)"))
    }

    @Test("deleting the account leaves nothing behind")
    func deleteEverything() throws {
        let log = WorkoutLog(context: container.mainContext)
        log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: athlete)
        profile.deleteEverything()
        #expect(profile.current() == nil)
        #expect(log.activeWorkout() == nil)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Gym>()) == 0)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Preferences>()) == 0)
    }
}
