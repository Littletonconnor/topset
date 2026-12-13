import Foundation
import Network
import Observation

/// Whether the phone has a connection right now, for the one quiet line a
/// screen shows while it's offline. Nothing waits on it: every tap still
/// writes to the phone, and sync sends the changes once it's back.
@MainActor
@Observable
public final class Connectivity {
    public private(set) var isOffline = false
    @ObservationIgnored private var monitor: NWPathMonitor?

    public init() {
        monitor = Self.watch { [weak self] offline in
            Task { @MainActor in self?.isOffline = offline }
        }
    }

    /// The path handler runs on the monitor's own queue, so it is built
    /// here, off the main actor, never as a main-actor closure.
    private nonisolated static func watch(_ update: @escaping @Sendable (Bool) -> Void) -> NWPathMonitor {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { path in update(path.status != .satisfied) }
        monitor.start(queue: DispatchQueue(label: "app.topset.connectivity"))
        return monitor
    }
}
