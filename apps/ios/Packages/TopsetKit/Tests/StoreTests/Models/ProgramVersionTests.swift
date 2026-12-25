import Contracts
import Foundation
import Testing

@testable import Store

@Suite("Program version")
struct ProgramVersionTests {
    private static func plan(_ name: String) -> ProgramSpec {
        ProgramSpec(name: name, goal: "strength", weeks: 8, days: [])
    }

    @Test("reads back the plan it was made with, however often it is read")
    func readsBack() {
        let version = ProgramVersion(number: 1, plan: Self.plan("Upper Lower"), authorName: "You", summary: "")
        #expect(version.plan == Self.plan("Upper Lower"))
        #expect(version.plan == Self.plan("Upper Lower"))
    }

    @Test("a plan replaced under the same version reads as the new one")
    func replaced() {
        let version = ProgramVersion(number: 1, plan: Self.plan("Before"), authorName: "You", summary: "")
        #expect(version.plan.name == "Before")
        version.planData = ProgramVersion.encode(Self.plan("After"))
        #expect(version.plan.name == "After")
    }
}
