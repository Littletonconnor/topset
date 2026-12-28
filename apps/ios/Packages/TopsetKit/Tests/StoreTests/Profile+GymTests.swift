import Contracts
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Profile: one gym")
struct ProfileGymTests {
    private let container: ModelContainer
    private let profile: Profile
    private let athlete: Athlete

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        profile = Profile(context: container.mainContext)
        athlete = profile.create(name: "Sam", account: .none)
    }

    private var queued: Set<String> {
        Set(((try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []).map(\.key))
    }

    @Test("a lifter with several gyms keeps the main one, as they named it, and the server hears about the rest")
    func keepsTheMainOne() throws {
        let main = try #require(athlete.defaultGym)
        main.name = "Downtown"
        main.barLb = 35
        let garage = Gym(name: "Garage", kind: .home, isDefault: false)
        athlete.gyms.append(garage)
        profile.save()
        let id = garage.id
        profile.keepOneGym(of: athlete)
        #expect(athlete.gyms.map(\.name) == ["Downtown"])
        #expect(athlete.defaultGym?.barLb == 35)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Gym>()) == 1)
        #expect(queued.contains("delete_gym:\(id)"))
    }

    @Test("a gym nobody named takes the usual name")
    func renames() {
        athlete.defaultGym?.name = "Commercial gym"
        profile.keepOneGym(of: athlete)
        #expect(athlete.defaultGym?.name == Gym.usualName)
    }

    @Test("a home gym starts with a home gym's kit")
    func home() {
        profile.trains(atHome: true, for: athlete)
        #expect(athlete.defaultGym?.equipment.contains(.cable) == false)
        #expect(athlete.defaultGym?.equipment.contains(.barbell) == true)
        #expect(athlete.defaultGym?.isAtHome == true)
    }

    @Test("a lift taken out stays out on the server's copy and on the next phone, and one tap adds it back")
    func removed() throws {
        let gym = try #require(athlete.defaultGym)
        gym.lifts.remove(["back-squat"])
        profile.save()
        let record = try #require(GymRecord(gym: gym))
        #expect(record.removedExercises == ["back-squat"])
        #expect(!Gym(restoring: record).lifts.has("back-squat"))
        #expect(!profile.gymLifts.has("back-squat"))
        #expect(profile.addBack("back-squat").has("back-squat"))
        #expect(gym.removedExercises.isEmpty)
    }

    @Test(
        "a lift taken out is in no swap, no ready-made program and no answer to a sore spot, and a new program says so")
    func offeredNowhere() throws {
        let gym = try #require(athlete.defaultGym)
        let first = try #require(
            Catalog.alternatives(to: "lying-leg-curl", fit: .lifter(in: container.mainContext)).first)
        gym.lifts.remove([first.id])
        profile.save()
        let fit = SwapFit.lifter(in: container.mainContext)
        #expect(!Catalog.alternatives(to: "lying-leg-curl", limit: 500, fit: fit).contains(first))
        #expect(!ReadyProgram.Input(athlete: athlete).canDo(first.id))

        let curl = Prescription(
            slotKey: "legs.1", exerciseID: first.id, sets: 3, reps: WireRange(min: 8, max: 12), target: .rpe)
        let day = ProgramDay(dayKey: "legs", name: "Legs", weekday: .mon, prescriptions: [curl])
        let plan = ProgramSpec(name: "Legs", goal: "muscle", weeks: 6, focus: [], days: [day])
        let row = ProgramFit.check(plan, in: container.mainContext).rows.first { $0.check == .kit }
        #expect(row?.detail == "\(first.name) isn't in My gym.")
    }
}
