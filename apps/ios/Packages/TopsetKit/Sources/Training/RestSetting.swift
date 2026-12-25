import Observation
import Synchronization

/// The rest the lifter set for compound lifts and accessories, in seconds.
/// It counts down after every lift that has no rest of its own.
public struct RestSetting: Equatable, Sendable {
    public var compound: Int
    public var accessory: Int

    public init(compound: Int = 150, accessory: Int = 90) {
        self.compound = compound
        self.accessory = accessory
    }

    /// The rest every plan and time estimate reads right now. Views that read it redraw when it changes.
    public static var current: RestSetting { RestSettingStore.shared.setting }

    /// A rest picked for a superset, to keep as its own: nil while it is only
    /// the usual one the sheet opened with, so the superset follows the setting.
    public static func own(_ picked: Int, was own: Int?, usual: Int) -> Int? {
        picked == own || picked != usual ? picked : nil
    }
}

/// Where the app keeps the lifter's rest for every screen to read, as it does
/// their unit. Observable, so a view that showed a rest redraws when it changes.
public final class RestSettingStore: Observable, Sendable {
    public static let shared = RestSettingStore()

    init() {}

    private let registrar = ObservationRegistrar()
    private let storage = Mutex(RestSetting())

    public var setting: RestSetting {
        get {
            registrar.access(self, keyPath: \.setting)
            return storage.withLock { $0 }
        }
        set {
            guard newValue != storage.withLock({ $0 }) else { return }
            registrar.withMutation(of: self, keyPath: \.setting) {
                storage.withLock { $0 = newValue }
            }
        }
    }
}
