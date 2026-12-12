import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One AI connection: since when, what it may do on its own, whether it sees
/// health data, and Disconnect. What it already did stays attributed to it.
struct ConnectionScreen: View {
    @Bindable var connection: AIConnection

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false

    var body: some View {
        Form {
            header
            abilities
            Section {
                Toggle(isOn: $connection.autoAcceptSessionTweaks) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Accept small tweaks automatically").foregroundStyle(Palette.ink)
                        Text("Only one-off changes to today's workout. Programs always need your OK.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                Toggle(isOn: $connection.sharesHealth) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Read health data").foregroundStyle(Palette.ink)
                        Text("Readiness, HRV, resting heart rate, sleep and bodyweight")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            }
            Section {
                Button("Disconnect \(connection.displayName)", role: .destructive) { confirming = true }
                    .foregroundStyle(Palette.alert)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(connection.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: connection.autoAcceptSessionTweaks) { Profile(context: context).save() }
        .onChange(of: connection.sharesHealth) { Profile(context: context).save() }
        .confirmationDialog(
            "Disconnect \(connection.displayName)?", isPresented: $confirming, titleVisibility: .visible
        ) {
            Button("Disconnect", role: .destructive) {
                Profile(context: context).disconnect(connection)
                dismiss()
            }
        } message: {
            Text(
                verbatim:
                    "\(connection.displayName) stops reading your training. What it already did stays in your change log."
            )
        }
    }

    private var header: some View {
        Section {
            VStack(spacing: Space.s2) {
                Image(systemName: "sparkles")
                    .font(.topsetTitle2)
                    .foregroundStyle(Palette.onAccent)
                    .frame(width: 64, height: 64)
                    .background(Palette.accent, in: .circle)
                    .accessibilityHidden(true)
                Text(verbatim: connection.displayName).font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(verbatim: Self.since(connection)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            .accessibilityElement(children: .combine)
        }
    }

    private var abilities: some View {
        Section {
            SettingsLabel("Read your training", symbol: "chart.bar.doc.horizontal")
            SettingsLabel("Propose programs and changes", symbol: "square.and.pencil")
            SettingsLabel("Save notes and reports", symbol: "pencil")
        } header: {
            SectionLabel("Can")
        } footer: {
            Text("It can never change a logged set. Nothing it drafts goes live until you accept it.")
        }
    }

    /// "Connected 2 Dec · last used 2 hours ago".
    static func since(_ connection: AIConnection) -> String {
        let connected = connection.connectedAt.formatted(.dateTime.day().month(.abbreviated))
        guard let used = connection.lastUsedAt else { return "Connected \(connected) · not used yet" }
        return "Connected \(connected) · last used \(used.formatted(.relative(presentation: .named)))"
    }
}
