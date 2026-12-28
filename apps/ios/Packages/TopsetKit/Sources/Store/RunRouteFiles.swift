import Foundation
import Training

/// The routes of finished runs, walks, hikes and rides, a small file each in
/// the app's own folder, with a copy in the lifter's account (`KeptFolder`). A
/// route shows where the lifter lives, so it never goes in a backup or an
/// export, and neither friends nor an AI can see it. Deleting the workout
/// deletes its route in both places.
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
        put(Data(route.text.utf8), workoutID: workoutID, exerciseID: exerciseID)
    }

    /// Every route here.
    func all() -> [(workoutID: String, exerciseID: String)] {
        let files = FileManager.default
        let root = folder.path(percentEncoded: false)
        return ((try? files.contentsOfDirectory(atPath: root)) ?? []).flatMap { workout in
            let inside = folder.appending(path: workout, directoryHint: .isDirectory).path(percentEncoded: false)
            return ((try? files.contentsOfDirectory(atPath: inside)) ?? []).filter { $0.hasSuffix(".txt") }
                .map { (workout, String($0.dropLast(4))) }
        }
    }

    /// Writes a route's text, one just recorded or one from the account.
    @discardableResult
    func put(_ text: Data, workoutID: String, exerciseID: String) -> Bool {
        do {
            let file = file(workoutID, exerciseID)
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var all = folder
            try all.setResourceValues(values)
            // Writable with the phone locked in a pocket.
            try text.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return true
        } catch {
            Diagnostics.report(error, area: "run-routes.save")
            return false
        }
    }

    /// Deletes a workout's routes, here and, with the next sync, in the account.
    func remove(workoutID: String, defaults: UserDefaults) {
        let list = KeptFileList(defaults)
        for route in all() where route.workoutID == workoutID {
            list.delete(KeptFolder.routeKey(workoutID: workoutID, exerciseID: route.exerciseID))
        }
        remove(folder.appending(path: workoutID, directoryHint: .isDirectory))
    }

    /// Deletes every route, as signing out, Delete all data and deleting the account do.
    public func removeAll() { remove(folder) }

    func file(_ workoutID: String, _ exerciseID: String) -> URL {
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
