import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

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

    @Test("finishing each step moves setup on, a new lifter past the gym and progression, and the last one ends it")
    func steps() {
        for step in SetupStep.allCases where ![.gym, .progression].contains(step) {
            #expect(athlete.setupStep == step)
            profile.finish(step, for: athlete)
        }
        #expect(athlete.setupStep == nil)
        profile.replaySetup(for: athlete)
        #expect(athlete.setupStep == .week)
    }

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

    @Test("deleting all data empties the training record and keeps the account and its queued sends")
    func deleteTrainingData() throws {
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start()
        log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: athlete)
        Outbox.enqueue(.putSession, recordID: workout.id, in: container.mainContext)
        profile.save()
        profile.deleteTrainingData()
        #expect(profile.current()?.id == athlete.id)
        #expect(log.activeWorkout() == nil)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Workout>()) == 0)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Gym>()) == 1)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Preferences>()) == 1)
        #expect(queued.contains("put_profile:\(athlete.id)"))
        #expect(!queued.contains("put_session:\(workout.id)"))
    }

    @Test("every model is either training data or part of the account")
    func modelsAreSorted() {
        let account: [any PersistentModel.Type] = [
            Athlete.self, Preferences.self, Gym.self, AIConnection.self, FeedbackMessage.self, HomeLayoutState.self,
            OutboxEntry.self,
        ]
        let names = { (models: [any PersistentModel.Type]) in Set(models.map { String(describing: $0) }) }
        #expect(names(Profile.trainingModels).union(names(account)) == names(TopsetSchemaV1.models))
        #expect(names(Profile.trainingModels).isDisjoint(with: names(account)))
    }
}
