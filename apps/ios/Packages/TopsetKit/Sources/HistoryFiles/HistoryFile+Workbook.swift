import Foundation

extension HistoryFile {
    /// Reads an export file as it came: a CSV, or an Excel workbook such as
    /// MacroFactor's, whose first sheet of sets is read.
    public static func read(_ data: Data, unit: Unit = .pounds, timeZone: TimeZone = .current) throws(Problem)
        -> HistoryFile
    {
        guard ZipArchive.isArchive(data) else {
            return try read(String(decoding: data, as: UTF8.self), unit: unit, timeZone: timeZone)
        }
        guard let book = try? Workbook(data) else { throw .unknownFormat }
        // MacroFactor names its sheet "Workout Log"; try sheets named for workouts first.
        let named = book.sheets.filter { $0.name.localizedCaseInsensitiveContains("workout") }
        let others = book.sheets.filter { !$0.name.localizedCaseInsensitiveContains("workout") }
        for sheet in named + others {
            guard let rows = try? book.rows(sheet), let start = Self.headerRow(rows) else { continue }
            return try read(rows: Array(rows[start...]), unit: unit, timeZone: timeZone)
        }
        throw .noWorkoutSheet
    }

    /// The first of a sheet's top rows that reads as a header, so a title
    /// row above the table is passed over.
    static func headerRow(_ rows: [[String]]) -> Int? {
        rows.prefix(10).firstIndex { Columns(header: $0) != nil }
    }
}
