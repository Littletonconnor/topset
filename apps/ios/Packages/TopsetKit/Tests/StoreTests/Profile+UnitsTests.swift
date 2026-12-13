import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Profile units")
struct ProfileUnitsTests {
    let container: ModelContainer
    let profile: Profile
    let athlete: Athlete

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        profile = Profile(context: container.mainContext, region: Locale(identifier: "en_US"))
        athlete = profile.create(
            name: "Connor", account: .init(email: nil, appleUserID: "apple"), goal: .strength, experience: .new)
    }

    @Test("the region picks a new lifter's unit")
    func region() {
        #expect(WeightUnit.forRegion(Locale(identifier: "en_US")) == .pounds)
        #expect(WeightUnit.forRegion(Locale(identifier: "en_GB")) == .kilograms)
        #expect(WeightUnit.forRegion(Locale(identifier: "de_DE")) == .kilograms)
    }

    @Test("a lifter in a metric region starts in kilograms, with a kilogram gym and steps")
    func createInKilograms() throws {
        let other = try TopsetStore.makeContainer(inMemory: true)
        let made = Profile(context: other.mainContext, region: Locale(identifier: "de_DE")).create(
            name: "Ana", account: .init(email: "ana@example.com", appleUserID: nil), goal: .strength,
            experience: .new)
        let gym = try #require(made.defaultGym)
        #expect(made.preferences?.units == .kilograms)
        #expect(loadText(gym.barLb, unit: .kilograms) == "20")
        #expect(loadText(made.preferences?.stepBarbellLb ?? 0, unit: .kilograms) == "2.5")
    }

    @Test("switching to kilograms moves gyms and steps, and back again restores pounds")
    func switching() throws {
        profile.setUnits(.kilograms, for: athlete)
        let gym = try #require(athlete.defaultGym)
        let kg = WeightUnit.kilograms
        #expect(athlete.preferences?.units == .kilograms)
        #expect(loadText(gym.barLb, unit: kg) == "20")
        #expect(gym.platesLb.map { loadText($0, unit: kg) } == ["20", "15", "10", "5", "2.5", "1.25"])
        #expect(loadText(athlete.preferences?.stepBarbellLb ?? 0, unit: kg) == "2.5")

        profile.setUnits(.pounds, for: athlete)
        #expect(gym.barLb == 45)
        #expect(gym.platesLb == [45, 35, 25, 10, 5, 2.5])
        #expect(athlete.preferences?.stepBarbellLb == 5)
    }

    @Test("switching units never changes a logged set")
    func history() throws {
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start()
        let squat = try #require(Catalog.exercise("back-squat"))
        let exercise = log.add(squat, to: workout, for: athlete)
        let set = try #require(exercise.orderedSets.first)
        log.update(set, loadLb: 225, reps: 5)
        log.log(set, via: .dock, restSeconds: 150)
        profile.setUnits(.kilograms, for: athlete)
        profile.setUnits(.pounds, for: athlete)
        #expect(set.loadLb == 225)
    }
}
