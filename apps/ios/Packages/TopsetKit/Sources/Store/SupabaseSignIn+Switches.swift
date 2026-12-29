import APIClient
import Contracts

/// What is turned on, asked outside of sync: beside signing in, and for a lifter with no account.
extension SupabaseSignIn {
    public func readSwitches() async {
        let api = TopsetAPI(baseURL: backend.api, token: "", transport: transport, onAnswer: Diagnostics.request)
        let list = await Self.switches { try await api.featuresForEveryone() }
        // Signed in while it was on its way: what is on for them alone came with that.
        guard let list, athleteID == nil else { return }
        FeatureSwitches.shared.take(list)
    }

    /// Nil when it can't be read: it is asked again before long.
    nonisolated static func switches(
        _ read: @Sendable () async throws -> FeatureListRecord
    ) async -> FeatureListRecord? {
        do {
            return try await read()
        } catch {
            Diagnostics.report(error, area: "auth.switches")
            return nil
        }
    }
}
