import Contracts
import Store
import SwiftData
import Testing
import Training

@testable import Programs

@MainActor
@Suite("Where a lifter trains, asked by Find my program")
struct TrainingPlaceTests {
    private let container: ModelContainer
    private let profile: Profile
    private let athlete: Athlete

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        profile = Profile(context: container.mainContext)
        athlete = profile.create(name: "Sam", account: .none, goal: .muscle, experience: .intermediate)
    }

    @Test("it starts from a gym with everything, and reads back what was picked")
    func roundTrip() {
        #expect(TrainingPlace(nil) == .gym)
        #expect(TrainingPlace(athlete) == .gym)
        TrainingPlace.home.save(for: athlete, in: profile)
        #expect(TrainingPlace(athlete) == .home)
        #expect(athlete.defaultGym?.equipment.contains(.cable) == false)
        #expect(athlete.defaultGym?.kit.contains("sled") == false)
        #expect(athlete.defaultGym?.dumbbellMaxLb == 50)
        TrainingPlace.gym.save(for: athlete, in: profile)
        #expect(athlete.defaultGym?.kit == Gym.commercialKit)
        #expect(athlete.defaultGym?.dumbbellMaxLb == 100)
    }

    @Test("a gym they named, or set their own dumbbells in, keeps both")
    func ownGym() {
        athlete.defaultGym?.name = "Garage"
        athlete.defaultGym?.dumbbellMaxLb = 80
        TrainingPlace.home.save(for: athlete, in: profile)
        #expect(athlete.gyms.map(\.name) == ["Garage"])
        #expect(athlete.defaultGym?.dumbbellMaxLb == 80)
    }

    @Test("the same answer again leaves a gym the lifter set up as it is")
    func untouched() {
        athlete.defaultGym?.equipment = [.barbell, .cable]
        TrainingPlace.gym.save(for: athlete, in: profile)
        #expect(athlete.defaultGym?.equipment == [.barbell, .cable])
    }
}
