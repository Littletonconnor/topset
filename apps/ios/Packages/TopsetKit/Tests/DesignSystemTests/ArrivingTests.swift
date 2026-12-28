import Foundation
import Testing

@testable import DesignSystem

@Suite("Arriving")
struct ArrivingTests {
    @Test("everything is at rest by the end, however many there are", arguments: [1, 2, 7, 30])
    func rests(count: Int) {
        for place in 0..<count {
            #expect(Turns.share(place, of: count, at: 1) == 1)
            #expect(Turns.share(place, of: count, at: 1.08) == 1)
        }
    }

    @Test("nothing has moved at the start, and each is behind the one before it")
    func order() {
        for place in 0..<5 { #expect(Turns.share(place, of: 5, at: 0) == 0) }
        let halfway = (0..<5).map { Turns.share($0, of: 5, at: 0.5) }
        #expect(halfway == halfway.sorted(by: >))
        #expect(halfway[0] == 1)
        #expect(halfway[4] == 0)
    }
}
