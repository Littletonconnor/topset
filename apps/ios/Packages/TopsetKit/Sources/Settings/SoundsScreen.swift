import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// You › Sounds and haptics: how much the phone taps back, whether Topset's
/// three sounds play, whether a run speaks its mile times, and a row to hear each sound.
struct SoundsScreen: View {
    @Bindable var preferences: Preferences
    @Environment(\.modelContext) private var context
    @Environment(\.cueSettings) private var cueSettings
    @AppStorage(RunVoice.key) private var speaksSplits = true

    var body: some View {
        Form {
            SceneSection(
                SceneCard(
                    "battle-ropes", title: preferences.sounds ? Text("Sounds on") : Text("Sounds off"),
                    detail: Text("Hear and feel every set, rest and best.")))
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
            Section(label: "Runs and walks") {
                Toggle(preferences.units == .pounds ? "Speak each mile" : "Speak each km", isOn: $speaksSplits)
                    .disabled(!preferences.sounds)
            } footer: {
                Text("Hear your time as you finish each one, over your music and on silent too.")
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
