import Foundation
import Testing

@testable import HistoryFiles

@Suite("Date reader")
struct DateReaderTests {
    @Test("durations: plain seconds, Strong's units, and clock style")
    func seconds() {
        #expect(DateReader.seconds("3600") == 3600)
        #expect(DateReader.seconds("1h 5m") == 3900)
        #expect(DateReader.seconds("45m 10s") == 2710)
        #expect(DateReader.seconds("1:05:00") == 3900)
        #expect(DateReader.seconds("45:10") == 2710)
        #expect(DateReader.seconds("soon") == nil)
    }
}
