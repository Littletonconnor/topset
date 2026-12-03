import DesignSystem
import History
import Home
import Programs
import Settings
import SwiftUI

/// The app's root: the floating Liquid Glass tab bar and one navigation stack
/// per tab. Features ask to go somewhere by naming a route; this view decides
/// what that opens, so features never depend on each other.
public struct RootView: View {
    @State private var selection: AppTab = .home
    private let version: String

    /// - Parameter version: shown in Settings, such as "1.0 (1)".
    public init(version: String) {
        self.version = version
    }

    public var body: some View {
        TabView(selection: $selection) {
            Tab(AppTab.home.title, systemImage: AppTab.home.symbol, value: .home) {
                HomeScreen(onRoute: open)
            }
            Tab(AppTab.programs.title, systemImage: AppTab.programs.symbol, value: .programs) {
                ProgramsScreen()
            }
            Tab(AppTab.history.title, systemImage: AppTab.history.symbol, value: .history) {
                HistoryScreen()
            }
            Tab(AppTab.you.title, systemImage: AppTab.you.symbol, value: .you) {
                SettingsScreen(version: version)
            }
        }
        // Volt as text fails contrast in light mode, so selected tabs use the
        // accent-text token, which darkens to olive there.
        .tint(Palette.accentText)
    }

    func open(_ route: HomeRoute) {
        selection = AppTab(route)
    }
}

extension AppTab {
    init(_ route: HomeRoute) {
        switch route {
        case .programs: self = .programs
        }
    }
}

#Preview("Dark") {
    RootView(version: "1.0 (1)").preferredColorScheme(.dark)
}

#Preview("Light") {
    RootView(version: "1.0 (1)").preferredColorScheme(.light)
}
