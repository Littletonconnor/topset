import Foundation
import Training

/// The routes of finished runs, walks, hikes and rides, a small file each in
/// the app's own folder on this iPhone. A route shows where the lifter lives,
/// so it never syncs, never goes in a backup or an export, and neither friends
/// nor an AI can see it: the database and the server never hear of it.
/// Deleting the workout deletes its route.
public struct RunRouteFiles: Sendable {
    /// Where Application Support keeps them.
    static let name = "RunRoutes"
    let folder: URL

    public init(folder: URL? = nil) {
        self.folder =
            folder ?? URL.applicationSupportDirectory.appending(path: Self.name, directoryHint: .isDirectory)
    }

    /// The route of one piece of cardio, read off the main actor; nil when none was kept.
    @concurrent
    public func load(workoutID: String, exerciseID: String) async -> RunRoute? {
        let file = file(workoutID, exerciseID)
        guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else { return nil }
        return Diagnostics.attempt { try String(contentsOf: file, encoding: .utf8) }.flatMap(RunRoute.init(text:))
    }

    public func save(_ route: RunRoute, workoutID: String, exerciseID: String) {
        do {
            let file = file(workoutID, exerciseID)
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var all = folder
            try all.setResourceValues(values)
            // Writable with the phone locked in a pocket.
            try Data(route.text.utf8).write(
                to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            Diagnostics.report(error, area: "run-routes.save")
        }
    }

    /// Deletes a workout's routes.
    func remove(workoutID: String) { remove(folder.appending(path: workoutID, directoryHint: .isDirectory)) }

    /// Deletes every route, as signing out, Delete all data and deleting the account do.
    public func removeAll() { remove(folder) }

    private func file(_ workoutID: String, _ exerciseID: String) -> URL {
        folder.appending(path: workoutID, directoryHint: .isDirectory).appending(path: "\(exerciseID).txt")
    }

    private func remove(_ url: URL) {
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return }
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            Diagnostics.report(error, area: "run-routes.remove")
        }
    }
}
