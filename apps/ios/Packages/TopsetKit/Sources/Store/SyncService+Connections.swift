import APIClient
import Foundation
import os

/// Connections watching.
extension SyncService {
    /// Reads the lifter's AI connections every few seconds for as long as the
    /// calling task runs, so Connect your AI moves on soon after the lifter
    /// approves the sign-in in their AI app. Run it from a screen's `.task`,
    /// which ends it when the screen goes.
    public func watchConnections(every interval: Duration = .seconds(3)) async {
        while !Task.isCancelled {
            if let configuration {
                do {
                    try await engine.pullConnections(using: try await configuration.api())
                } catch AuthError.signedOut, APIError.unauthorized {
                    status = .needsSignIn
                    return
                } catch {
                    SyncEngine.log.error("Could not read connections: \(String(describing: error), privacy: .public)")
                    Diagnostics.report(error, area: "sync.read-connections")
                }
            }
            try? await Task.sleep(for: interval)
        }
    }
}
