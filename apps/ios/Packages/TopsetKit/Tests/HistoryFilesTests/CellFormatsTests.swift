import Foundation
import Testing

@testable import HistoryFiles

@Suite("Cell formats")
struct CellFormatsTests {
    @Test("built-in formats: 14 is a date, 22 a date and time, 46 an elapsed time, 0 a number")
    func builtIn() {
        #expect(CellFormats.kind(id: 14, code: nil) == .date)
        #expect(CellFormats.kind(id: 22, code: nil) == .dateTime)
        #expect(CellFormats.kind(id: 46, code: nil) == .time)
        #expect(CellFormats.kind(id: 0, code: nil) == .number)
        #expect(CellFormats.kind(id: 2, code: nil) == .number)
    }

    @Test("custom formats read by their letters, skipping quoted text, escapes and colours")
    func custom() {
        #expect(CellFormats.kind(code: "yyyy\\-mm\\-dd") == .date)
        #expect(CellFormats.kind(code: "d mmm yyyy h:mm") == .dateTime)
        #expect(CellFormats.kind(code: "[h]:mm:ss") == .time)
        #expect(CellFormats.kind(code: "mm:ss") == .time)
        #expect(CellFormats.kind(code: "0.0 \"lbs\"") == .number)
        #expect(CellFormats.kind(code: "[Red]0.00") == .number)
        #expect(CellFormats.kind(code: "General") == .number)
    }

    @Test("serials become the day the sheet shows, with a time when it has one")
    func dates() {
        let formats = CellFormats(kinds: [.number, .date, .dateTime, .time])
        #expect(formats.text(46_357, style: 1) == "2026-12-01")
        #expect(formats.text(46_357.3125, style: 2) == "2026-12-01 07:30:00")
        #expect(formats.text(46_357, style: 2) == "2026-12-01")
        #expect(formats.text(1.0 / 24, style: 3) == "3600")
        #expect(CellFormats(kinds: [.date], date1904: true).text(44_895, style: 0) == "2026-12-01")
    }

    @Test("days since 1970 to calendar dates, leap days and dates before 1970 included")
    func civil() {
        #expect(CellFormats.civil(0) == (1970, 1, 1))
        #expect(CellFormats.civil(-1) == (1969, 12, 31))
        #expect(CellFormats.civil(11_016) == (2000, 2, 29))
        #expect(CellFormats.civil(20_788) == (2026, 12, 1))
    }

    @Test("numbers keep their digits; whole ones drop the decimal point")
    func numbers() {
        let formats = CellFormats(kinds: [])
        #expect(formats.text(225, style: 0) == "225")
        #expect(formats.text(61.25, style: 4) == "61.25")
        #expect(formats.text(-2.5, style: 0) == "-2.5")
    }
}
