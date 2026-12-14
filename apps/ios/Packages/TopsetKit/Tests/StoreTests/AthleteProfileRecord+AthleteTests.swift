import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Profile record from the athlete")
struct AthleteProfileRecordAthleteTests {
    @Test("what setup let the lifter skip gets the contract's fallbacks")
    func fallbacks() {
        let athlete = Athlete(
            displayName: " ", email: nil, appleUserID: nil, signIn: .email, goal: .muscle, experience: .new)
        athlete.limits = [TrainingLimit(area: "left shoulder", note: "No overhead pressing")]
        let record = AthleteProfileRecord(athlete: athlete)
        #expect(record.displayName == "Lifter")
        #expect(record.schedule.sessionMinutes == 60)
        #expect(record.goal == "muscle")
        #expect(record.constraints.map(\.area) == ["left shoulder"])
    }

    @Test("pinned exercise notes travel sorted by exercise; blank text unpins")
    func pinnedNotes() {
        let athlete = Athlete(
            displayName: "Connor", email: nil, appleUserID: nil, signIn: .email, goal: .muscle, experience: .new)
        athlete.pin("  Seat 4, pin 6 ", to: "leg-press")
        athlete.pin("Hooks on 9", to: "back-squat")
        athlete.pin("Elbows in", to: "barbell-curl")
        athlete.pin("   ", to: "barbell-curl")
        let record = AthleteProfileRecord(athlete: athlete)
        #expect(record.exerciseNotes.map(\.exerciseID) == ["back-squat", "leg-press"])
        #expect(record.exerciseNotes.last?.note == "Seat 4, pin 6")
        #expect(athlete.pinnedNote(for: "barbell-curl") == nil)
    }
}
