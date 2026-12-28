import Contracts
import Foundation
import Testing
import Training

@testable import Store

@Suite("Kept values")
struct KeptValuesTests {
    let defaults: UserDefaults
    let values: KeptValues

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "kept-values-\(UUID().uuidString)"))
        values = KeptValues(defaults)
    }

    /// Sends what changed, and answers the names.
    private func send() -> [String] {
        let changes = values.changes()
        values.recordSent(changes)
        return changes.map { "\($0.key)\($0.value == nil ? " gone" : "")" }
    }

    @Test("only what changed since the last time goes up, and what was taken away is said once")
    func changes() {
        defaults.set(150, forKey: CardioTargetWeek.key)
        defaults.set(["2026-12-21 leg-press"], forKey: TakenLifts.key)
        defaults.set("https://example.com", forKey: "TopsetServer")
        #expect(send() == [CardioTargetWeek.key, TakenLifts.key])
        #expect(send().isEmpty)
        defaults.set(200, forKey: CardioTargetWeek.key)
        defaults.removeObject(forKey: TakenLifts.key)
        #expect(send() == [CardioTargetWeek.key, "\(TakenLifts.key) gone"])
        #expect(send().isEmpty)
    }

    @Test("names that carry an id go up too")
    func withID() {
        defaults.set([1, 2], forKey: CheckInBuilder.openedKey("prg_1"))
        #expect(send() == ["checkIn.opened.prg_1"])
    }

    @Test("everything comes back on an empty phone, and nothing of it is sent again")
    func comesBack() throws {
        CardioMemory(defaults).choose(.outdoorWalk)
        defaults.set(150, forKey: CardioTargetWeek.key)
        let account = values.changes()
        let new = try #require(UserDefaults(suiteName: "kept-values-new-\(UUID().uuidString)"))
        KeptValues(new).take(account)
        #expect(new.integer(forKey: CardioTargetWeek.key) == 150)
        #expect(CardioMemory(new).choices == CardioMemory(defaults).choices)
        #expect(KeptValues(new).changes().isEmpty)
    }

    @Test("a change made here since it was last sent stands; one from before the first send gives way")
    func whoWins() throws {
        let theirs = try #require(KeptText.text(of: 90))
        let item = KeptItemRecord(key: CardioTargetWeek.key, value: theirs)
        defaults.set(150, forKey: CardioTargetWeek.key)
        values.take([item])
        #expect(defaults.integer(forKey: CardioTargetWeek.key) == 90)
        defaults.set(200, forKey: CardioTargetWeek.key)
        values.take([KeptItemRecord(key: CardioTargetWeek.key, value: nil)])
        #expect(defaults.integer(forKey: CardioTargetWeek.key) == 200)
        #expect(send() == [CardioTargetWeek.key])
        values.take([KeptItemRecord(key: CardioTargetWeek.key, value: nil)])
        #expect(defaults.object(forKey: CardioTargetWeek.key) == nil)
    }

    @Test("a name this version doesn't know, or one about the phone, is never written")
    func unknown() throws {
        let text = try #require(KeptText.text(of: "x"))
        values.take([.init(key: "TopsetServer", value: text), .init(key: "from.the.future", value: text)])
        #expect(defaults.object(forKey: "TopsetServer") == nil)
        #expect(defaults.object(forKey: "from.the.future") == nil)
    }

    @Test("a row goes up like a value, and only its own delete takes it back")
    func rows() {
        let row = KeptItemRecord(key: "import/imp_1", value: "{}")
        #expect(values.changes(and: [row]) == [row])
        values.recordSent([row])
        #expect(values.changes(and: [row]).isEmpty)
        #expect(values.changes().isEmpty)
        values.takeBack(row.key)
        #expect(values.changes() == [KeptItemRecord(key: row.key, value: nil)])
        values.recordSent(values.changes())
        #expect(values.changes().isEmpty)
    }

    @Test("signing out leaves nothing for the next lifter")
    func forget() {
        defaults.set(150, forKey: CardioTargetWeek.key)
        defaults.set("gym,practice", forKey: StarterRow.doneKey)
        defaults.set(true, forKey: "health.asked")
        values.recordSent(values.changes())
        values.recordRead(through: "2026-12-28T00:00:00Z", at: .now)
        KeptFileList(defaults).agree("photo/a.jpg", version: "1")
        values.forget()
        #expect(defaults.object(forKey: CardioTargetWeek.key) == nil)
        #expect(defaults.object(forKey: StarterRow.doneKey) == nil)
        #expect(defaults.bool(forKey: "health.asked"))
        #expect(values.readThrough == nil)
        #expect(KeptFileList(defaults).onAccount.isEmpty)
        #expect(values.changes().isEmpty)
    }

    @Test("Delete all data takes the training and keeps how the lifter likes the app")
    func forgetTraining() {
        defaults.set(150, forKey: CardioTargetWeek.key)
        defaults.set(false, forKey: RunVoice.key)
        values.recordSent(values.changes())
        values.forgetTraining()
        #expect(defaults.object(forKey: CardioTargetWeek.key) == nil)
        #expect(!RunVoice.isOn(defaults))
        // The account dropped it with the rest, so it goes up again.
        #expect(send() == [RunVoice.key])
    }

    @Test("the account is read at once, then every few minutes")
    func due() {
        let now = Date(timeIntervalSince1970: 1_798_000_000)
        #expect(values.isDue(at: now))
        values.recordRead(through: "2026-12-28T00:00:00Z", at: now)
        #expect(!values.isDue(at: now.addingTimeInterval(60)))
        #expect(values.isDue(at: now.addingTimeInterval(KeptValues.readInterval)))
    }

    @Test("a request stays under the largest the server takes")
    func batches() {
        let long = String(repeating: "x", count: 300_000)
        let items = (0..<3).map { KeptItemRecord(key: "\($0)", value: long) }
        #expect(KeptValues.batches(of: items).map(\.count) == [1, 1, 1])
        let small = (0..<700).map { KeptItemRecord(key: "\($0)", value: "1") }
        #expect(KeptValues.batches(of: small).map(\.count) == [500, 200])
        #expect(KeptValues.batches(of: []).isEmpty)
    }

    @Test("lifting the values out for sync stays inside its budget")
    func snapshotBudget() throws {
        for index in 0..<200 {
            defaults.set(["answer \(index)", "another"], forKey: "checkIn.answered.week-\(index)")
        }
        let clock = ContinuousClock()
        let times = (0..<10).map { _ in clock.measure { _ = values.snapshot() } }
        let limit = try WorkoutLogTests.budget("kept_values")
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "kept_values took \(fastest), budget \(limit) ms")
        #expect(values.snapshot()?.changes(and: []).count == 200)
    }
}
