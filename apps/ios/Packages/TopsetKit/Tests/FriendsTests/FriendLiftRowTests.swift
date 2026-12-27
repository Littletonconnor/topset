import Foundation
import Store
import Testing
import Training

@testable import Contracts
@testable import Friends

@MainActor
@Suite("A friend's lift on their page")
struct FriendLiftRowTests {
    private func lift(_ load: Double? = nil, since start: TrainedLiftRecord.Start? = nil, gain: Double? = nil)
        -> TrainedLiftRecord
    {
        TrainedLiftRecord(
            exerciseID: "back-squat", lastDate: nil,
            weight: load.map { TrainedLiftRecord.Weight(loadLb: $0, was: start) }, gainPct: gain)
    }

    private func october(_ load: Double) -> TrainedLiftRecord.Start {
        TrainedLiftRecord.Start(loadLb: load, since: "2026-10-01", wholeMonth: true)
    }

    private func figure(_ lift: TrainedLiftRecord) -> FriendLiftRow.Figure? {
        FriendLiftRow.Figure(lift, unit: .pounds)
    }

    private func progress(_ lift: TrainedLiftRecord, unit: WeightUnit = .pounds) -> FriendLiftRow.Progress? {
        FriendLiftRow.Progress(lift, unit: unit, now: LocalDate.date(from: "2026-12-24") ?? .distantPast)
    }

    @Test("a shared weight shows as the weight they lift, whatever the gain")
    func weight() {
        #expect(figure(lift(222.5, gain: 6))?.value == "222.5 lb")
        #expect(figure(lift(222.5, gain: 6))?.caption == "Weight")
        #expect(figure(lift(222.5, gain: 6))?.isGain == false)
    }

    @Test("a private weight says which way it moved, never a percent, green only when they got stronger")
    func words() {
        #expect(figure(lift(gain: 6))?.value == "Stronger")
        #expect(figure(lift(gain: 6))?.isGain == true)
        #expect(figure(lift(gain: -1.4))?.isGain == false)
        #expect(figure(lift(gain: -1.4))?.value == "Lower")
        #expect(figure(lift(gain: 0))?.value == "Same")
        #expect(figure(lift(gain: 0.04))?.value == "Same")
        #expect(figure(lift()) == nil)
    }

    @Test("under the name is how far the weight has come, in the words of the lifter's own list")
    func moved() {
        let first = TrainedLiftRecord.Start(loadLb: 200, since: "2026-12-07", wholeMonth: false)
        #expect(progress(lift(222, since: october(200)))?.gained == "22 lb")
        #expect(progress(lift(222, since: october(200)))?.words == "since October")
        #expect(progress(lift(210, since: first))?.words == "since Dec 7")
        #expect(progress(lift(200, since: october(200)))?.gained == nil)
        #expect(progress(lift(200, since: october(200)))?.words == "Same since October")
        #expect(progress(lift(192, since: october(200)))?.gained == nil)
        #expect(progress(lift(192, since: october(200)))?.words == "8 lb lower since October")
        let kilograms = WeightUnit.kilograms
        let heavier = lift(kilograms.toPounds(100), since: october(kilograms.toPounds(90)))
        #expect(progress(heavier, unit: kilograms)?.gained == "10 kg")
    }

    @Test("nothing to count from leaves the day they last did it, and a private weight says nothing here")
    func quiet() {
        #expect(progress(lift(200)) == nil)
        #expect(progress(lift(gain: 6)) == nil)
    }
}
