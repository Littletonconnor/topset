import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import AppFeature

@MainActor
@Suite("Start workout from Siri and the controls")
struct QuickStartTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private func signUp() {
        Profile(context: container.mainContext).create(
            name: "Sam", account: .none, goal: .strength, experience: .intermediate)
    }

    @Test("starts nothing until someone has signed up")
    func setup() {
        #expect(QuickStart.start(in: container.mainContext) == nil)
    }

    @Test("starts one workout, however often it's asked")
    func once() throws {
        signUp()
        let first = try #require(QuickStart.start(in: container.mainContext))
        #expect(QuickStart.start(in: container.mainContext)?.id == first.id)
        #expect(WorkoutLog(context: container.mainContext).activeWorkout()?.id == first.id)
    }
}
