import Foundation
import Testing
import Training

@testable import WatchSync

@Suite("What the phone says")
struct PhoneStateTests {
    @Test("the same news sent later is the same news")
    func says() {
        let first = PhoneState(
            sentAt: noon, received: [:], unit: .kilograms, countsRepsLeft: true, gym: WeightUnit.kilograms.standardGym)
        var later = first
        later.sentAt = noon.addingTimeInterval(60)
        #expect(first.says(later))
        later.today = .init(name: "Lower A", lifts: ["Back squat"])
        #expect(!first.says(later))
    }
}
