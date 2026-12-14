import Testing

@testable import Home

@Suite("Clearing a finding")
struct PendingClearTests {
    @Test("Undo puts the finding back and dismisses nothing")
    func undo() {
        var pending = PendingClear()
        #expect(pending.clear("ins_a") == nil)
        #expect(pending.id == "ins_a")
        pending.undo()
        #expect(pending.id == nil)
        #expect(pending.take() == nil)
    }

    @Test("when the toast goes, the finding is dismissed once")
    func timeout() {
        var pending = PendingClear()
        _ = pending.clear("ins_a")
        #expect(pending.take() == "ins_a")
        #expect(pending.take() == nil)
    }

    @Test("clearing a second finding dismisses the first")
    func clearTwice() {
        var pending = PendingClear()
        _ = pending.clear("ins_a")
        #expect(pending.clear("ins_b") == "ins_a")
        #expect(pending.id == "ins_b")
        #expect(pending.take() == "ins_b")
    }

    @Test("clearing the same finding twice holds it once")
    func sameTwice() {
        var pending = PendingClear()
        _ = pending.clear("ins_a")
        #expect(pending.clear("ins_a") == nil)
        #expect(pending.take() == "ins_a")
    }
}
