import Foundation
import Testing

@testable import Training

@Suite("Recordings of cardio already in Topset")
struct RunMatchClaimsTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    /// A 45-minute spin class on Monday, `hours` after the start of the day's first.
    func spin(_ hours: Double = 0, minutes: Double = 45, _ change: (inout RunRecording) -> Void = { _ in })
        -> RunRecording
    {
        var spin = RunRecording(
            start: start.addingTimeInterval(hours * 3600), metres: 0, seconds: minutes * 60, isOnFoot: false,
            detail: 0, replaceable: true, kind: .cycling, day: "2026-12-21")
        change(&spin)
        return spin
    }

    /// The same class with only its day known.
    func loose(minutes: Double = 45, metres: Double = 0, kind: CardioKind = .cycling) -> RunRecording {
        spin(minutes: minutes) {
            $0.isLoose = true
            $0.metres = metres
            $0.kind = kind
        }
    }

    @Test("a class an AI logged at a made-up hour is the one the band recorded that evening")
    func loggedByAI() {
        let claims = RunMatch.claims(
            own: [loose(minutes: 40.25, metres: 14_484)], recordings: [spin(9, minutes: 46)])
        #expect(claims == [RunClaim(own: 0, recording: 0, knowsStart: true)])
    }

    @Test("two classes in a day stay two: the nearest in length is taken")
    func twoClasses() {
        let claims = RunMatch.claims(
            own: [loose()], recordings: [spin(5, minutes: 55), spin(9, minutes: 46)])
        #expect(claims == [RunClaim(own: 0, recording: 1, knowsStart: true)])
    }

    @Test("a second app's copy of the class goes with it")
    func secondCopy() {
        let claims = RunMatch.claims(
            own: [loose()], recordings: [spin(9, minutes: 45), spin(9.05, minutes: 41)])
        #expect(claims.map(\.recording) == [0, 1])
        #expect(claims.map(\.knowsStart) == [true, false])
    }

    @Test("another day, another kind, or a very different length is another workout")
    func different() {
        let own = [loose()]
        #expect(RunMatch.claims(own: own, recordings: [spin(9) { $0.day = "2026-12-22" }]).isEmpty)
        #expect(RunMatch.claims(own: own, recordings: [spin(9) { $0.kind = .rowing }]).isEmpty)
        #expect(RunMatch.claims(own: own, recordings: [spin(9, minutes: 20)]).isEmpty)
        // A made-up hour that lands on another kind of class is chance.
        #expect(RunMatch.claims(own: own, recordings: [spin(0) { $0.kind = .rowing }]).isEmpty)
    }

    @Test("one tracked here is matched by its time only")
    func tracked() {
        #expect(RunMatch.claims(own: [spin()], recordings: [spin(9)]).isEmpty)
        #expect(
            RunMatch.claims(own: [spin()], recordings: [spin(0.1)])
                == [RunClaim(own: 0, recording: 0, knowsStart: false)])
    }

    @Test("HIIT in one app and mixed cardio in the other can be one class")
    func names() {
        let claims = RunMatch.claims(
            own: [loose(kind: .intervals)], recordings: [spin(9) { $0.kind = .other }])
        #expect(claims.count == 1)
    }

    @Test("a class logged with neither time nor length takes both from the recording")
    func onlyTheDay() {
        let claims = RunMatch.claims(
            own: [loose(minutes: 0, metres: 14_484)], recordings: [spin(9), spin(9.02)])
        #expect(claims.count == 2)
    }
}
