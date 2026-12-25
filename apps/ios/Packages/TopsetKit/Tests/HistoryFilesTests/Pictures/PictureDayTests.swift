import Foundation
import Testing

@testable import HistoryFiles

@Suite("Days in pictures")
struct PictureDayTests {
    private func read(_ text: String, region: String = "en_US") -> Date? {
        var calendar = PictureReaderTests.calendar
        calendar.locale = Locale(identifier: region)
        return PictureDay(now: PictureReaderTests.day(2026, 1, 10) ?? .now, calendar: calendar).read(text)
    }

    @Test(
        "the ways apps and people write a day",
        arguments: [
            "Monday, Dec 21, 2025", "21 December 2025", "December 21st", "Sun 21 Dec", "2025-12-21", "12/21/25",
            "21.12.2025",
        ])
    func written(_ text: String) {
        #expect(read(text) == PictureReaderTests.day(2025, 12, 21))
    }

    @Test("a day that could be two is read the way the phone's region writes it")
    func region() {
        #expect(read("03/04/2025") == PictureReaderTests.day(2025, 3, 4))
        #expect(read("03/04/2025", region: "en_GB") == PictureReaderTests.day(2025, 4, 3))
    }

    @Test("today and yesterday; sets, times and days to come are none")
    func others() {
        #expect(read("Yesterday at 7:02 AM") == PictureReaderTests.day(2026, 1, 9))
        #expect(read("Today") == PictureReaderTests.day(2026, 1, 10))
        for text in ["185 x 8", "1h 5m", "Decline Press", "Mar 4, 2027", "Feb 31, 2025"] {
            #expect(read(text) == nil, "\(text)")
        }
    }
}
