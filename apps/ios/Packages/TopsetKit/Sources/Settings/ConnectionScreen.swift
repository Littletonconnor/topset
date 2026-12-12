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
            Section {
                LabeledContent(
                    "Connected since", value: connection.connectedAt.formatted(date: .abbreviated, time: .omitted))
                LabeledContent("Last used") {
                    Text(
                        verbatim: connection.lastUsedAt?.formatted(.relative(presentation: .named))
                            ?? String(localized: "Not yet"))
                }
            }
            Section {
                Toggle(isOn: $connection.autoAcceptSessionTweaks) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Accept small tweaks automatically")
                        Text("Only one-off changes to today's workout. Programs always need your OK.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                Toggle(isOn: $connection.sharesHealth) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Read health data")
                        Text("Readiness, HRV, resting heart rate, sleep and bodyweight")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            } header: {
                SectionLabel(verbatim: "What \(connection.displayName) can do")
            } footer: {
                Text(
                    verbatim:
                        "\(connection.displayName) can always read your workouts and propose changes as drafts. It can never change a logged set."
                )
            }
            Section {
                Button("Disconnect \(connection.displayName)", role: .destructive) { confirming = true }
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
}
