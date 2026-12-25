import Testing

@testable import HistoryFiles

@Suite("History CSV")
struct HistoryCSVTests {
    @Test("quoted fields keep commas, doubled quotes and line breaks")
    func quoted() {
        let rows = HistoryCSV.rows("a,b,c\n\"Push, heavy\",\"said \"\"go\"\"\",\"two\nlines\"\n")
        #expect(rows == [["a", "b", "c"], ["Push, heavy", "said \"go\"", "two\nlines"]])
    }

    @Test("semicolons, a byte-order mark, CRLF and blank lines")
    func semicolons() {
        let rows = HistoryCSV.rows("\u{FEFF}Date;Reps\r\n2024-03-02;8\r\n\r\n")
        #expect(rows == [["Date", "Reps"], ["2024-03-02", "8"]])
    }

    @Test("empty fields are kept in place")
    func emptyFields() {
        #expect(HistoryCSV.rows("a,,c") == [["a", "", "c"]])
    }
}
