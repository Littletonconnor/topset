import Foundation
import Synchronization
import Testing

@testable import AppFeature

@Suite("What ran through a freeze", .serialized)
struct StallLooksTests {
    @Test("a long turn is looked at until it ends, and a short one never")
    func longTurns() async throws {
        let looks = StallLooks()
        let doing = Mutex<UInt>(1)
        looks.start { [doing.withLock { $0 }] }
        let began = ContinuousClock.now
        looks.turnEnded()

        doing.withLock { $0 = 2 }
        looks.turnBegan()
        looks.turnEnded()
        try await Task.sleep(for: .milliseconds(120))
        doing.withLock { $0 = 3 }
        looks.turnBegan()
        try await Task.sleep(for: .milliseconds(400))
        looks.turnEnded()
        let ended = ContinuousClock.now

        let found = looks.looks(during: began...ended)
        #expect(found.contains([3]) && !found.contains([2]))
        try await Task.sleep(for: .milliseconds(100))
        #expect(looks.looks(during: ended...ContinuousClock.now).count <= found.count)
        #expect(looks.looks(during: (began - .seconds(9))...(began - .seconds(8))).isEmpty)
    }

    #if canImport(Darwin) && arch(arm64)
        @Test("on an iPhone, a freeze names the code that held the main thread")
        @MainActor
        func namesTheCode() throws {
            let looks = StallLooks()
            let began = ContinuousClock.now
            looks.start()
            holdTheScreen(for: .milliseconds(500))
            looks.turnEnded()
            let paths = HeavyPath.among(looks.looks(during: began...ContinuousClock.now))
            let heaviest = try #require(paths.first)
            let names = heaviest.calls.compactMap { MainStack.place(of: $0)?.name }
            #expect(names.contains { $0.contains("holdTheScreen") }, "\(names)")
        }

        @MainActor
        @inline(never)
        private func holdTheScreen(for time: Duration) {
            let end = ContinuousClock.now + time
            while ContinuousClock.now < end {}
        }
    #endif
}
