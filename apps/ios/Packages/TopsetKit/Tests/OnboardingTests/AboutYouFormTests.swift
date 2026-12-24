import Store
import SwiftData
import Testing
import Training

@testable import Onboarding

@MainActor
@Suite("About you form")
struct AboutYouFormTests {
    @Test("Continue waits for both goal and experience")
    func canContinue() {
        var form = AboutYouForm()
        #expect(!form.canContinue)
        form.goal = .strength
        #expect(!form.canContinue)
        form.experience = .new
        #expect(form.canContinue)
    }

    @Test("the welcome again starts from the answers already given")
    func answered() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let athlete = Profile(context: container.mainContext).create(
            name: "Sam", account: .none, goal: .muscle, experience: .new)
        let form = AboutYouForm(athlete)
        #expect(form.canContinue)
        #expect(form.goal == .muscle)
        #expect(form.experience == .new)
        #expect(form.savedName == "Sam")
    }

    @Test("the saved name is trimmed and capped at 40 characters")
    func savedName() {
        #expect(AboutYouForm(name: "  Connor \n").savedName == "Connor")
        #expect(AboutYouForm(name: String(repeating: "a", count: 60)).savedName.count == 40)
    }
}
