import Store
import Testing
import Training

@Suite("Move wheels")
struct MoveWheelsTests {
    private func wheels(
        _ id: String, loadLb: Double? = nil, amount: HIITMove.Amount = .seconds(40), unit: WeightUnit = .pounds
    )
        throws -> MoveWheels
    {
        let exercise = try #require(Catalog.exercise(id))
        return MoveWheels(
            exercise, move: HIITMove(exerciseID: id, name: "", loadLb: loadLb, amount: amount), unit: unit)
    }

    @Test("dumbbells come in dumbbell weights, and kettlebells in theirs too")
    func weights() throws {
        let squat = try wheels("goblet-squat")
        #expect(squat.loadsLb.starts(with: [3, 5, 8, 10, 12, 15, 20]) && !squat.loadsLb.contains(53))
        #expect(try wheels("kettlebell-swing").loadsLb.contains(53))
        #expect(try wheels("goblet-squat", unit: .kilograms).loadsLb.contains(WeightUnit.kilograms.toPounds(12.5)))
    }

    @Test("what the lifter used last is always on the wheels")
    func own() throws {
        let odd = try wheels("goblet-squat", loadLb: 37.5, amount: .seconds(37))
        #expect(odd.loadsLb.contains(37.5) && odd.seconds.contains(37))
        #expect(odd.loadsLb == odd.loadsLb.sorted())
        let same = try wheels("goblet-squat", loadLb: 35.01)
        #expect(same.fitted(HIITMove(exerciseID: "", name: "", loadLb: 35.01)).loadLb == 35)
    }

    @Test("a hold has a time only, and an assisted lift no weight")
    func kinds() throws {
        let plank = try wheels("plank")
        #expect(plank.reps.isEmpty && !plank.loadsLb.isEmpty)
        #expect(plank.fitted(HIITMove(exerciseID: "plank", name: "", amount: .reps(10))).amount == .seconds(40))
        let assisted = try #require(Catalog.all.first { $0.tracking == .assistedReps })
        #expect(MoveWheels(assisted, move: HIITMove(assisted)).loadsLb.isEmpty)
    }
}
