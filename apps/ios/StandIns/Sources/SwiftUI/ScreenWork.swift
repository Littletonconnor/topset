/// The work a screen started in `task`, so a reading knows whether more is on its way. A page read off the main
/// thread arrives late on a busy computer, and until it does the screen looks settled.
@MainActor final class ScreenWork {
    /// Work still going after this, such as a watch on the clock, never ends: nothing waits for it.
    private static let patience = Duration.seconds(1)
    /// Where on a screen such work starts, so only the first reading of it waits. Work that does end, late on a
    /// busy computer, takes its place off again.
    private static var endless: Set<String> = []

    private struct Running {
        let place: String
        let since: ContinuousClock.Instant
        let task: Task<Void, Never>
    }

    private var running: [Int: Running] = [:]
    private var started = 0

    func start(at place: String, _ action: @escaping () async -> Void) {
        started += 1
        let id = started
        let task = Task { [weak self] in
            await action()
            // Cancelled work is gone from here already, and its ending says nothing.
            if self?.running.removeValue(forKey: id) != nil { Self.endless.remove(place) }
        }
        running[id] = Running(place: place, since: .now, task: task)
    }

    func cancel(at isPlace: (String) -> Bool) {
        for (id, work) in running where isPlace(work.place) {
            work.task.cancel()
            running[id] = nil
        }
    }

    /// Waits until some of the work is done.
    /// - Returns: false when there is none to wait for.
    func finishesSome() async -> Bool {
        let before = Set(running.keys)
        while !Task.isCancelled {
            guard before.isSubset(of: running.keys) else { return true }
            for work in running.values where work.since.duration(to: .now) > Self.patience {
                Self.endless.insert(work.place)
            }
            guard running.values.contains(where: { !Self.endless.contains($0.place) }) else { return false }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return false
    }
}
