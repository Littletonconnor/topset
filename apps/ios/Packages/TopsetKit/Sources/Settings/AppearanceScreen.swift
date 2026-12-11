import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Appearance: dark, light, or following iOS.
struct AppearanceScreen: View {
    @Bindable private var preferences: Preferences
    @Environment(\.modelContext) private var context

    init(athlete: Athlete) {
        preferences = athlete.preferences ?? Preferences()
    }

    var body: some View {
        Form {
            Section {
                ForEach([Preferences.Appearance.dark, .light, .system], id: \.self) { appearance in
                    ChoiceRow(appearance.title, isSelected: preferences.appearance == appearance) {
                        preferences.appearance = appearance
                        Profile(context: context).save()
                    }
                }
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
