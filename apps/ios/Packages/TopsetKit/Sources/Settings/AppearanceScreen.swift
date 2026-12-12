import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Appearance: dark, light, or following iOS.
struct AppearanceScreen: View {
    @Bindable var preferences: Preferences
    @Environment(\.modelContext) private var context

    var body: some View {
        Form {
            Section {
                HStack(alignment: .top, spacing: 0) {
                    ForEach([Preferences.Appearance.dark, .light, .system], id: \.self) { appearance in
                        AppearanceChoice(appearance: appearance, isSelected: preferences.appearance == appearance) {
                            preferences.appearance = appearance
                            Profile(context: context).save()
                        }
                    }
                }
                .padding(.vertical, Space.s2)
            } footer: {
                Text("Automatic follows iOS. The Live Activity on the Lock Screen is always dark.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: preferences.appearance)
    }
}
