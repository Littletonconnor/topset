import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Home
@testable import Store

@MainActor
@Suite("Home's health rows")
struct HomeDataLoadTests {
    private let container: ModelContainer
    private let now = Date.now

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private func latest() throws -> [Date] {
        try container.mainContext.fetch(HomeData.latestHealth()).map(\.updatedAt)
    }

    @Test("the one row Home watches moves when a day is logged, changed or deleted, however old the day")
    func latestHealthMoves() throws {
        let log = BodyLog(context: container.mainContext)
        #expect(try latest().isEmpty)
        let today = try #require(log.record(.bodyweightLb, value: 182, at: now, now: now))
        #expect(try latest() == [now])
        let earlier = now.addingTimeInterval(-3 * 86_400)
        let old = try #require(log.record(.bodyweightLb, value: 184, at: earlier, now: now.addingTimeInterval(10)))
        #expect(try latest() == [now.addingTimeInterval(10)])
        log.record(.bodyweightLb, value: 183, at: now, now: now.addingTimeInterval(20))
        #expect(try latest() == [now.addingTimeInterval(20)])
        log.delete(old, now: now.addingTimeInterval(30))
        #expect(try latest() == [now.addingTimeInterval(30)])
        #expect(today.deletedAt == nil)
    }
}
