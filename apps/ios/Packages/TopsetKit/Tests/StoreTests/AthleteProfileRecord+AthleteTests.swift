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
}
