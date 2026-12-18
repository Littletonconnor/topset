import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Sounds and haptics: how much the phone taps back, whether Topset's
/// three sounds play, and a row to hear each one.
struct SoundsScreen: View {
    @Bindable var preferences: Preferences
    @Environment(\.modelContext) private var context
    @Environment(\.cueSettings) private var cueSettings

    var body: some View {
        Form {
            Section {
                Picker("Haptics", selection: $preferences.haptics) {
                    ForEach(Preferences.Haptics.allCases, id: \.self) { level in
                        Text(level.title).tag(level)
                    }
                }
                .pickerStyle(.menu)
                Toggle("Sounds", isOn: $preferences.sounds)
            } footer: {
                Text(verbatim: preferences.haptics.detail)
            }
            Section(label: "Hear them") {
                ForEach(Chime.allCases, id: \.self) { chime in
                    Button {
                        CuePlayer.shared.preview(chime, settings: cueSettings)
                    } label: {
                        HStack {
                            Text(chime.title).foregroundStyle(Palette.ink)
                            Spacer()
                            Image(systemName: "play.circle.fill").font(.title2).foregroundStyle(Palette.accentText)
                        }
                    }
                    .accessibilityLabel(Text("Play \(chime.title)"))
                }
            } footer: {
                Text("Workout sounds play over your music and follow the Ring/Silent switch. These play on silent too.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Sounds and haptics")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: preferences.haptics) { Profile(context: context).save() }
        .onChange(of: preferences.sounds) { Profile(context: context).save() }
        .cue(.selection, trigger: preferences.haptics)
    }
}

extension Preferences.Haptics {
    var title: LocalizedStringKey {
        switch self {
        case .full: "Full"
        case .minimal: "Minimal"
        case .off: "Off"
        }
    }

    /// What each level keeps.
    var detail: String {
        switch self {
        case .full: String(localized: "A tap for every set, plus timers, bests and a finished workout.")
        case .minimal: String(localized: "Only rest over, new bests, a finished workout and errors.")
        case .off: String(localized: "No haptics from Topset. Sounds stay as set.")
        }
    }
}

extension Chime {
    var title: LocalizedStringResource {
        switch self {
        case .restOver: "Rest over"
        case .newBest: "New best"
        case .workoutDone: "Workout done"
        }
    }
}
