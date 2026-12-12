import Foundation

/// The iPhone rows of `perf-budgets.json`, which `scripts/xcode.sh perf`
/// hands to the test runner as `PERF_BUDGETS` (the file's path), so a limit
/// lives in one place.
enum Budgets {
    /// The limit for the budget with this id; nil when the file or the id is missing.
    static func limit(_ id: String) -> Double? {
        guard let path = ProcessInfo.processInfo.environment["PERF_BUDGETS"],
            let data = FileManager.default.contents(atPath: path),
            let file = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let rows = file["budgets"] as? [[String: Any]]
        else { return nil }
        return rows.first { $0["id"] as? String == id }?["limit"] as? Double
    }
}
