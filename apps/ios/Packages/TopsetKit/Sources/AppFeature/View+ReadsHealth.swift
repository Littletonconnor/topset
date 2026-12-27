import Health
import History
import SwiftUI

extension View {
    /// Lets History's pages reach what only Apple Health holds: the routes a watch recorded, and steps.
    func readsHealth(through health: HealthService) -> some View {
        environment(\.recordedRoute, RecordedRoute { await health.route(of: $0) })
            .environment(
                \.stepsAccess,
                StepsAccess {
                    await health.needsAsking()
                } ask: {
                    await health.askForSteps()
                })
    }
}
