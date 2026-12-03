import DesignSystem
import SwiftUI

/// The You tab: profile and every settings screen, grouped as in iOS Settings.
public struct SettingsScreen: View {
    private let version: String

    /// - Parameter version: the marketing version and build, such as "1.0 (1)".
    public init(version: String) {
        self.version = version
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("About") {
                    LabeledContent("Version", value: version)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsScreen(version: "1.0 (1)")
}
