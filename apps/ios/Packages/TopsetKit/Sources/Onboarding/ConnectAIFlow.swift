import Store
import SwiftUI

/// Connect your AI outside onboarding: the same three screens (choose your
/// app, steps, connected), shown as a sheet from You › AI connections and
/// from Home. `AppFeature` presents it.
public struct ConnectAIFlow: View {
    private enum Route: Hashable {
        case steps(AIClient)
        case connected(connectionID: String)
    }

    @Environment(\.dismiss) private var dismiss
    @State private var path: [Route]

    /// - Parameter client: the app picked already, as in You › AI connections'
    ///   rows, to open straight on its steps; nil starts at Choose your app.
    public init(client: AIClient? = nil) {
        _path = State(initialValue: client.map { [.steps($0)] } ?? [])
    }

    public var body: some View {
        NavigationStack(path: $path) {
            ConnectAIScreen(onChoose: { path.append(.steps($0)) })
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .steps(let client):
                        ConnectStepsScreen(client: client) { path.append(.connected(connectionID: $0.id)) }
                    case .connected(let id):
                        ConnectedScreen(
                            connectionID: id,
                            onContinue: { dismiss() },
                            onConnectAnother: { path.removeAll() }
                        )
                    }
                }
        }
    }
}
