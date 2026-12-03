import DesignSystem
import SwiftUI

/// Where Home asks to go. Features never import each other, so Home names a
/// destination and `AppFeature` decides what opens.
public enum HomeRoute: Equatable, Sendable {
    case programs
}

/// The Home tab: today's session and the Start button. Until programs exist it
/// shows the empty state, with the way forward in the thumb zone.
public struct HomeScreen: View {
    private let onRoute: (HomeRoute) -> Void

    public init(onRoute: @escaping (HomeRoute) -> Void) {
        self.onRoute = onRoute
    }

    public var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("No program yet", systemImage: "figure.strengthtraining.traditional")
            } description: {
                Text("Build one yourself or ask your AI. Today's session shows up here.")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.bg)
            .navigationTitle("Today")
            .safeAreaBar(edge: .bottom) {
                PrimaryButton("Set up a program") { onRoute(.programs) }
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
    }
}

#Preview {
    HomeScreen { _ in }
}
