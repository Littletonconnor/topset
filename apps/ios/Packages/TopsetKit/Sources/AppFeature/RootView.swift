import DesignSystem
import Onboarding
import Store
import SwiftData
import SwiftUI

/// The app's root: onboarding until the profile exists, then the tabs.
public struct RootView: View {
    private let version: String
    private let sync: SyncService

    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    /// Stands in for Supabase Auth until the app is connected to it.
    @State private var signIn = OnDeviceSignIn()

    /// - Parameters:
    ///   - version: shown in Settings, such as "1.0 (1)".
    ///   - sync: started by `AppScene`; screens only read its status.
    public init(version: String, sync: SyncService) {
        self.version = version
        self.sync = sync
    }

    public var body: some View {
        Group {
            if let athlete = athletes.first {
                AppTabs(athlete: athlete, version: version, sync: sync)
                    .transition(.opacity)
            } else {
                OnboardingFlow(signIn: signIn) { _ in }
                    .transition(.opacity)
            }
        }
        .animation(.smooth, value: athletes.isEmpty)
        // Volt as text fails contrast in light mode, so tinted controls use the
        // accent-text token, which darkens to olive there.
        .tint(Palette.accentText)
    }
}

#Preview("Dark") {
    if let container = try? TopsetStore.makeContainer(inMemory: true) {
        RootView(version: "1.0 (1)", sync: SyncService(container: container))
            .modelContainer(container)
            .preferredColorScheme(.dark)
    }
}
