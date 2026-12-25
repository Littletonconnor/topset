import Store
import Testing
import Training

@testable import Contracts
@testable import Friends

@MainActor
@Suite("A friend's lift on their page")
struct FriendLiftRowTests {
    private func figure(e1rm: Double? = nil, gain: Double? = nil) -> FriendLiftRow.Figure? {
        FriendLiftRow.Figure(
            TrainedLiftRecord(exerciseID: "back-squat", lastDate: nil, e1rmLb: e1rm, gainPct: gain), unit: .pounds)
    }

    @Test("a shared weight shows as an est. max, whatever the gain")
    func weight() {
        #expect(figure(e1rm: 243.6, gain: 6)?.value == "244 lb")
        #expect(figure(e1rm: 243.6, gain: 6)?.caption == "Est. max")
        #expect(figure(e1rm: 243.6, gain: 6)?.isGain == false)
    }

    @Test("a private weight shows as percent, green only when they got stronger")
    func percent() {
        #expect(figure(gain: 6)?.value == "+6%")
        #expect(figure(gain: 6)?.isGain == true)
        #expect(figure(gain: -1.4)?.isGain == false)
        #expect(figure(gain: 0)?.value == "0%")
        #expect(figure() == nil)
    }
}
