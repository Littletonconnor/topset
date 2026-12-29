import Foundation

/// The lifter's run routes as the account knows them: a key for each file, its
/// bytes, and where the bytes of one from the account go.
struct KeptFolder: Sendable {
    private static let routeStart = "route/"

    let routes: RunRouteFiles

    init(routes: RunRouteFiles = RunRouteFiles()) {
        self.routes = routes
    }

    static func routeKey(workoutID: String, exerciseID: String) -> String { "\(routeStart)\(workoutID)/\(exerciseID)" }

    /// Every file here. None carries a version: a route never changes once it is made.
    @concurrent
    func here() async -> [String: String?] {
        let keys = routes.all().map { Self.routeKey(workoutID: $0.workoutID, exerciseID: $0.exerciseID) }
        return Dictionary(keys.map { ($0, nil) }) { first, _ in first }
    }

    /// What to send for a file; nil when it can't be read now, as with the phone locked.
    @concurrent
    func bytes(of key: String) async -> Data? {
        url(of: key).flatMap { try? Data(contentsOf: $0) }
    }

    /// Writes a file that came from the account. False when the phone is out of space or the key means nothing here.
    @concurrent
    func write(_ data: Data, as key: String) async -> Bool {
        guard let (workoutID, exerciseID) = Self.route(key) else { return false }
        return routes.put(data, workoutID: workoutID, exerciseID: exerciseID)
    }

    /// Deletes a file the lifter deleted on another phone.
    @concurrent
    func remove(_ key: String) async {
        guard let url = url(of: key), FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
            return
        }
        Diagnostics.attempt { try FileManager.default.removeItem(at: url) }
    }

    private func url(of key: String) -> URL? {
        guard let (workoutID, exerciseID) = Self.route(key) else { return nil }
        return routes.file(workoutID, exerciseID)
    }

    /// What a route's key names; nil for any other key, and for one that would lead out of its folder.
    private static func route(_ key: String) -> (workoutID: String, exerciseID: String)? {
        guard key.hasPrefix(routeStart) else { return nil }
        let parts = key.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 3, !parts.contains(where: { $0.isEmpty || $0.hasPrefix(".") }) else { return nil }
        return (parts[1], parts[2])
    }
}
