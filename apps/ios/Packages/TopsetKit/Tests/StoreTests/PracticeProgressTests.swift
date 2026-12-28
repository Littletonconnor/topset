import Testing

@testable import Store

@Suite("What was tried in the practice")
struct PracticeProgressTests {
    @Test("each page is kept once, and nothing kept reads as nothing tried")
    func keeps() {
        #expect(PracticeProgress.names("").isEmpty)
        let two = PracticeProgress.adding("rate", to: PracticeProgress.adding("log", to: ""))
        #expect(PracticeProgress.names(two) == ["log", "rate"])
        #expect(PracticeProgress.adding("log", to: two) == two)
    }
}
