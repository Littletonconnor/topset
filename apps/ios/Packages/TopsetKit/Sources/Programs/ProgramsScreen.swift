import DesignSystem
import SwiftUI

/// The Programs tab: the active program, drafts from your AI, and past blocks.
public struct ProgramsScreen: View {
    public init() {}

    public var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("No programs", systemImage: "list.bullet.rectangle")
            } description: {
                Text("Programs you build, and drafts from your AI, show up here.")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.bg)
            .navigationTitle("Programs")
        }
    }
}

#Preview {
    ProgramsScreen()
}
