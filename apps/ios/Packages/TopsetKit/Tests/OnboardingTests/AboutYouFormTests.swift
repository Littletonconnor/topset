import Store
import SwiftData
import Testing
import Training

@testable import Onboarding

@MainActor
@Suite("About you form")
struct AboutYouFormTests {
    let container: ModelContainer
    let profile: Profile

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        profile = Profile(context: container.mainContext)
    }

    @Test("a lifter who just signed up has nothing picked, and Save waits for both answers")
    func blank() {
        let athlete = profile.create(name: "Sam", account: .none)
        var form = AboutYouForm(athlete)
        #expect(form.name == "Sam")
        #expect(form.goal == nil && form.experience == nil && !form.canSave)
        form.goal = .strength
        #expect(!form.canSave)
        form.save(to: athlete, in: profile)
        #expect(!athlete.basicsAnswered)
        form.experience = .new
        #expect(form.canSave)
        form.save(to: athlete, in: profile)
        #expect(athlete.basicsAnswered)
        #expect(athlete.goal == .strength)
        #expect(athlete.experience == .new)
    }

    @Test("opened again it starts from the answers already given")
    func answered() {
        let form = AboutYouForm(profile.create(name: "Sam", account: .none, goal: .muscle, experience: .new))
        #expect(form.canSave)
        #expect(form.goal == .muscle)
        #expect(form.experience == .new)
        #expect(form.savedName == "Sam")
    }

    @Test("the saved name is trimmed and capped at 40 characters")
    func savedName() {
        var form = AboutYouForm(profile.create(name: "", account: .none))
        form.name = "  Connor \n"
        #expect(form.savedName == "Connor")
        form.name = String(repeating: "a", count: 60)
        #expect(form.savedName.count == 40)
    }
}
