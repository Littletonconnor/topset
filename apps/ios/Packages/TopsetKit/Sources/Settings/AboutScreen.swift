import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › About Topset: the version, how Topset works with AI, and the
/// welcome again for anyone who skipped setup.
struct AboutScreen: View {
    let athlete: Athlete
    let version: String

    @Environment(\.modelContext) private var context
    @State private var confirmingReplay = false

    var body: some View {
        Form {
            Section {
                VStack(spacing: Space.s2) {
                    StackMark(size: 44)
                    Text(verbatim: "topset").font(.topsetWordmark).tracking(-1.2).foregroundStyle(Palette.ink)
                    Text(verbatim: "Version \(version)").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Space.s4)
                .listRowBackground(Color.clear)
                .accessibilityElement(children: .combine)
            }
            Section {
                NavigationLink("How Topset works with AI") { HowAIWorksScreen() }
                Button("Show the welcome again") { confirmingReplay = true }
            } footer: {
                Text("Replays setup. Your data is kept.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("About Topset")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Show the welcome again?", isPresented: $confirmingReplay, titleVisibility: .visible) {
            Button("Show setup") { Profile(context: context).replaySetup(for: athlete) }
        } message: {
            Text("Setup opens from Your week. Every answer is already filled in, and your data is kept.")
        }
    }
}

/// What a connected AI can and can't do, in plain words.
private struct HowAIWorksScreen: View {
    var body: some View {
        Form {
            Section(label: "It reads") {
                Text(
                    "Your profile, workouts, programs, bests and readiness. Health data only if you turn it on for that AI."
                )
            }
            Section(label: "It proposes") {
                Text(
                    "Programs and changes arrive as drafts. You review each one; nothing goes live until you accept it."
                )
            }
            Section(label: "It never") {
                Text(
                    "Changes a logged set, or acts without leaving a trace. Every change is in the change log, and any of them can be undone."
                )
            }
            Section(label: "How it connects") {
                Text(
                    "Through Topset's MCP server at \(AIClient.serverAddress). You approve each app with a sign-in and can disconnect it any time."
                )
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Topset and AI")
        .navigationBarTitleDisplayMode(.inline)
    }
}
