import Observation
import Synchronization

/// Where the app keeps the lifter's friends' names for every screen to read, set by `friendNames()` whenever the
/// friends change. Observable, so a view that wrote "Riley" redraws when a second one joins.
public final class FriendNamesSetting: Observable, Sendable {
    public static let shared = FriendNamesSetting()

    init() {}

    private let registrar = ObservationRegistrar()
    private let storage = Mutex(FriendNames([]))

    public var names: FriendNames {
        get {
            registrar.access(self, keyPath: \.names)
            return storage.withLock { $0 }
        }
        set {
            guard newValue != storage.withLock({ $0 }) else { return }
            registrar.withMutation(of: self, keyPath: \.names) {
                storage.withLock { $0 = newValue }
            }
        }
    }
}

extension FriendNames {
    /// The names every screen shows right now.
    public static var current: FriendNames { FriendNamesSetting.shared.names }

    public init(friendsIn people: [FriendRecord]) {
        self.init(people.filter { !$0.me }.map(\.displayName))
    }
}
