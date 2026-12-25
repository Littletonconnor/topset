import Store
import SwiftUI
import Training

/// How a run's page finds the route a watch or another app recorded, which
/// only Apple Health holds. The app sets it once, over its tabs.
public struct RecordedRoute {
    let read: (RunSummary) async -> RunRoute?

    public init(read: @escaping (RunSummary) async -> RunRoute?) { self.read = read }
}

extension EnvironmentValues {
    @Entry public var recordedRoute: RecordedRoute?
}
