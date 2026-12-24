import HealthKit
import Testing
import Training

@testable import Health

@Suite("Cardio from Apple Health")
@MainActor
struct RunImportTests {
    @Test("every kind of Health workout read is an exercise Topset counts as cardio")
    func everyType() {
        for type in RunImport.types {
            for place in [RunImport.Place.indoors, .outdoors, .openWater] {
                #expect(CardioExercises.isCardio(RunImport.exerciseID(type, place: place)))
            }
        }
    }

    @Test("a ride indoors, or with no distance and no word on where, is a spin class")
    func rides() {
        func ride(_ said: RunImport.Place?, metres: Double) -> String {
            RunImport.exerciseID(.cycling, place: .init(said: said, metres: metres))
        }
        #expect(ride(.indoors, metres: 20_000) == "spin-bike")
        #expect(ride(nil, metres: 0) == "spin-bike")
        #expect(ride(nil, metres: 20_000) == "outdoor-cycling")
        #expect(ride(.outdoors, metres: 0) == "outdoor-cycling")
    }

    @Test("runs and walks go where they always did")
    func onFoot() {
        #expect(RunImport.exerciseID(.running, place: .outdoors) == RunExercises.outdoor)
        #expect(RunImport.exerciseID(.running, place: .indoors) == RunExercises.treadmill)
        #expect(RunImport.exerciseID(.walking, place: .indoors) == RunExercises.treadmillWalk)
        #expect(RunImport.exerciseID(.hiking, place: .outdoors) == RunExercises.hike)
        #expect(RunImport.exerciseID(.swimming, place: .openWater) == "open-water-swim")
    }

    @Test("a lifter who allowed runs before there were classes still gets new workouts in the background")
    func readTypes() {
        #expect(HealthService.runReadTypes.isSubset(of: HealthService.readTypes))
        #expect(!HealthService.runReadTypes.contains(HKQuantityType(.distanceCycling)))
        #expect(HealthService.readTypes.contains(HKQuantityType(.distanceCycling)))
    }

    @Test("Health gets a class as its own kind of workout")
    func written() {
        #expect(WorkoutExport.activityType(.intervals) == .highIntensityIntervalTraining)
        #expect(WorkoutExport.distanceType(.dance) == nil)
        #expect(WorkoutExport.distanceTypes.contains(HKQuantityType(.distanceCycling)))
    }
}
