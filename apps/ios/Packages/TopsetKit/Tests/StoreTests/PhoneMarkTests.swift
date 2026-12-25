import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Phone mark")
struct PhoneMarkTests {
    // Other suites save while these run, so only what must change a mark is checked here.
    @Test("a save from any context makes the next mark differ")
    func saves() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let before = PhoneMark("today")
        let context = ModelContext(container)
        context.insert(ExerciseStats(exerciseID: "back-squat", name: "Back Squat", performedAt: .now))
        try context.save()
        #expect(PhoneMark("today") != before)
    }

    @Test("a changed setting makes the next mark differ")
    func settings() throws {
        let before = PhoneMark("today")
        let name = "phone-mark-tests"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.set(UUID().uuidString, forKey: "answer")
        defaults.removePersistentDomain(forName: name)
        #expect(PhoneMark("today") != before)
    }

    @Test("other inputs make a different mark")
    func inputs() {
        #expect(PhoneMark("2026-12-24") != PhoneMark("2026-12-25"))
    }
}
