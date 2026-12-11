import DesignSystem
import Store
import SwiftUI

/// You › Your data: the change log, and where your data lives and syncs.
struct DataScreen: View {
    let syncStatus: SyncService.Status
    let onChangeLog: () -> Void

    var body: some View {
        Form {
            Section {
                Button(action: onChangeLog) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Change log").foregroundStyle(Palette.ink)
                            Text("Every edit by you or your AI, with Undo")
                                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    } icon: {
                        Image(systemName: "clock.arrow.circlepath").foregroundStyle(Palette.accentText)
                    }
                }
            } footer: {
                Text("Your data is yours. Your AI sees the same structure Topset stores.")
            }
            Section {
                LabeledContent("Sync", value: SettingsScreen.text(for: syncStatus))
            } footer: {
                Text(
                    "Workouts are saved on this phone first, so logging never waits for the network. Everything syncs when you're back online."
                )
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Your data")
        .navigationBarTitleDisplayMode(.inline)
    }
}
