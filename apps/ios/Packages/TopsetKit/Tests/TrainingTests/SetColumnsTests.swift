import Testing

@testable import Training

@Suite("Set columns")
struct SetColumnsTests {
    private func set(load: Double? = nil, reps: Int? = nil, seconds: Double? = nil, metres: Double? = nil) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: nil, durationS: seconds, distanceM: metres)
    }

    @Test("each type gets its own columns")
    func columns() {
        #expect(SetColumns(tracking: .weightReps, loadMode: .weight).columns == [.load(.plain), .reps])
        #expect(SetColumns(tracking: .reps, loadMode: .repsOnly).columns == [.reps])
        #expect(SetColumns(tracking: .reps, loadMode: .added).columns == [.load(.added), .reps])
        #expect(SetColumns(tracking: .assistedReps, loadMode: .weight).columns == [.load(.assist), .reps])
        #expect(SetColumns(tracking: .time, loadMode: .repsOnly).columns == [.time])
        #expect(SetColumns(tracking: .weightTime, loadMode: .weight).columns == [.load(.plain), .time])
        #expect(
            SetColumns(tracking: .weightDistance, loadMode: .weight, scale: .short).columns
                == [.load(.plain), .distance(.short)])
        #expect(
            SetColumns(tracking: .distanceTime, loadMode: .repsOnly, scale: .metres).columns
                == [.distance(.metres), .time])
    }

    @Test("headings name the unit")
    func titles() {
        let carry = SetColumns(tracking: .weightDistance, loadMode: .weight, scale: .short)
        #expect(carry.columns.map { carry.title($0, unit: .pounds) } == ["lb", "yd"])
        #expect(carry.columns.map { carry.title($0, unit: .kilograms) } == ["kg", "m"])
        let assisted = SetColumns(tracking: .assistedReps, loadMode: .weight)
        #expect(assisted.columns.map { assisted.title($0, unit: .pounds) } == ["−lb", "Reps"])
    }

    @Test("a set reads in one line")
    func figures() {
        let lift = SetColumns(tracking: .weightReps, loadMode: .weight)
        #expect(lift.figure(of: set(load: 185, reps: 8), unit: .pounds) == "185 × 8")
        #expect(lift.figure(of: set(reps: 8), unit: .pounds) == "8 reps")
        let plank = SetColumns(tracking: .time, loadMode: .repsOnly)
        #expect(plank.figure(of: set(seconds: 45), unit: .pounds) == "0:45")
        #expect(plank.figure(of: set(reps: 50), unit: .pounds) == "0:50")
        let carry = SetColumns(tracking: .weightDistance, loadMode: .weight, scale: .short)
        #expect(carry.figure(of: set(load: 70, metres: 36.576), unit: .pounds) == "70 × 40 yd")
        let rower = SetColumns(tracking: .distanceTime, loadMode: .repsOnly, scale: .metres)
        #expect(rower.figure(of: set(seconds: 118, metres: 500), unit: .pounds) == "500 m in 1:58")
        let assisted = SetColumns(tracking: .assistedReps, loadMode: .weight)
        #expect(assisted.figure(of: set(load: 40, reps: 8), unit: .pounds) == "−40 × 8")
    }

    @Test("a set is ready to log once its measure is in")
    func complete() {
        let plank = SetColumns(tracking: .time, loadMode: .repsOnly)
        #expect(plank.isComplete(set(seconds: 45), needsWeight: false))
        #expect(!plank.isComplete(set(), needsWeight: false))
        let carry = SetColumns(tracking: .weightDistance, loadMode: .weight)
        #expect(!carry.isComplete(set(metres: 40), needsWeight: true))
        #expect(carry.isComplete(set(load: 70, metres: 40), needsWeight: true))
        let treadmill = SetColumns(tracking: .distanceTime, loadMode: .repsOnly, scale: .long)
        #expect(treadmill.isComplete(set(seconds: 1800), needsWeight: false))
        #expect(!treadmill.isComplete(set(), needsWeight: false))
    }

    @Test("cardio never reads seconds from reps")
    func cardioReps() {
        let rower = SetColumns(tracking: .distanceTime, loadMode: .repsOnly, scale: .metres)
        #expect(rower.text(.time, of: set(reps: 12)) == "–")
    }
}
