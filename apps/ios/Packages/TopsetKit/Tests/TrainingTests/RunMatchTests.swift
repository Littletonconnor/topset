import Foundation
import Testing

@testable import Training

@Suite("The same run recorded twice")
struct RunMatchTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("a watch and a phone app on one outing match")
    func same() {
        #expect(RunMatch.same((start, 5000), (start.addingTimeInterval(90), 5150)))
    }

    @Test("two runs the same day, or one much longer, don't")
    func different() {
        #expect(!RunMatch.same((start, 5000), (start.addingTimeInterval(3600), 5000)))
        #expect(!RunMatch.same((start, 5000), (start.addingTimeInterval(30), 5600)))
        #expect(!RunMatch.same((start, 0), (start, 0)))
    }

    private func spin(_ offset: Double, minutes: Double, isOnFoot: Bool = false) -> RunRecording {
        RunRecording(
            start: start.addingTimeInterval(offset), metres: 0, seconds: minutes * 60, isOnFoot: isOnFoot, detail: 0,
            replaceable: true)
    }

    @Test("a class from two apps matches by being on at the same time, with no distance")
    func sameClass() {
        #expect(RunMatch.same(spin(0, minutes: 45), spin(240, minutes: 40)))
        #expect(!RunMatch.same(spin(0, minutes: 45), spin(2700, minutes: 20)))
        #expect(!RunMatch.same(spin(0, minutes: 45), spin(0, minutes: 0)))
        #expect(!RunMatch.same(spin(0, minutes: 45, isOnFoot: true), spin(0, minutes: 45, isOnFoot: true)))
    }

    @Test("a treadmill run on the belt and the wrist is one run, whatever each says it measured")
    func sameTreadmill() {
        let belt = RunRecording(start: start, metres: 5000, seconds: 1800, detail: 0, replaceable: false)
        let wrist = RunRecording(
            start: start.addingTimeInterval(200), metres: 4300, seconds: 1700, detail: 2, replaceable: true)
        #expect(RunMatch.same(belt, wrist))
    }
}
