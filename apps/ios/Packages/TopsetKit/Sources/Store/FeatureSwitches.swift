import Contracts
import Foundation
import Observation

/// What the server has turned on for this lifter, read with everything else once a minute. The last answer
/// is kept, so a feature stays on or off with no signal, and it leaves with the account. A new account starts with all of
/// them off.
@MainActor
@Observable
public final class FeatureSwitches {
    public static let shared = FeatureSwitches()

    static let key = "features.latest"

    private var latest: FeatureListRecord?
    private let defaults: UserDefaults
    private let build: Int?

    /// - Parameter build: this app's build, "682.1"; the first number is the one that counts up.
    init(_ defaults: UserDefaults = .standard, build: String = SyncEngine.build) {
        self.defaults = defaults
        self.build = build.split(separator: ".").first.flatMap { Int($0) }
        latest = defaults.data(forKey: Self.key).flatMap { data in
            Diagnostics.attempt { try WireFormat.decoder().decode(FeatureListRecord.self, from: data) }
        }
    }

    public func isOn(_ feature: Feature) -> Bool { latest?.features.contains(feature.rawValue) ?? false }

    /// The server has moved on from this build, so the lifter is asked to update.
    public var needsUpdate: Bool {
        guard let build, let oldest = latest?.oldestBuild else { return false }
        return build < oldest
    }

    func take(_ list: FeatureListRecord) {
        guard list != latest else { return }
        latest = list
        defaults.set(Diagnostics.attempt { try WireFormat.encoder().encode(list) }, forKey: Self.key)
    }

    /// The account is leaving this phone. What this build needs stays true.
    func forget() {
        guard let latest else { return }
        take(FeatureListRecord(features: [], oldestBuild: latest.oldestBuild))
    }
}
