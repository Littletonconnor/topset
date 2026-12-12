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
    @State private var confirmingCrash = false

    var body: some View {
        Form {
            Section {
                VStack(spacing: 10) {
                    StackMark(size: 48)
                        .frame(width: 84, height: 84)
                        .background(Palette.bg, in: .rect(cornerRadius: Radius.lg, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                                .strokeBorder(Palette.fillControlStrong, lineWidth: 1)
                        }
                        .environment(\.colorScheme, .dark)
                        .padding(.bottom, Space.s1)
                    Text(verbatim: "Topset").font(.topsetTitle2).foregroundStyle(Palette.ink)
                    Text("Log the set. Your AI does the rest.").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    Text(verbatim: "Version \(version)").font(.caption).monospacedDigit().foregroundStyle(Palette.ink3)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                .accessibilityElement(children: .combine)
            }
            Section {
                NavigationLink {
                    HowAIWorksScreen()
                } label: {
                    SettingsLabel(
                        "Topset and AI", detail: "What your AI reads, proposes and never does", symbol: "sparkles")
                }
            }
            Section {
                Button("Show the welcome again") { confirmingReplay = true }
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.accentText)
            } footer: {
                Text("Setup opens from Your week. Every answer is already filled in, and your data is kept.")
            }
            testCrash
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

    /// TestFlight builds only: proves a crash reaches the report, with Topset's file and line.
    @ViewBuilder private var testCrash: some View {
        if Diagnostics.canCrashForTest {
            Section {
                Button("Send a test crash", role: .destructive) { confirmingCrash = true }
            } footer: {
                Text("TestFlight builds only. Topset closes at once, and the report is sent when you open it again.")
            }
            .confirmationDialog(
                "Close Topset with a test crash?", isPresented: $confirmingCrash, titleVisibility: .visible
            ) {
                Button("Crash now", role: .destructive) { Diagnostics.crashForTest() }
            } message: {
                Text("Nothing is lost. Open Topset again to send the report.")
            }
        }
    }
}

/// What a connected AI can and can't do, in plain words.
private struct HowAIWorksScreen: View {
    var body: some View {
        Form {
            Section {
            } footer: {
                Text("Topset has no chatbot. The AI you already use connects to Topset and works with your training.")
                    .font(.topsetFootnote)
            }
            Section(label: "It reads") {
                line("Workouts, sets and notes", symbol: "list.bullet")
                line("Programs and their versions", symbol: "chart.bar.doc.horizontal")
                line("Health data, only if you allow it", symbol: "heart")
            }
            Section(label: "It proposes") {
                line("New programs, as drafts", symbol: "square.and.pencil")
                line("Changes to a program or today's workout", symbol: "slider.horizontal.3")
                line("Notes and progress reports", symbol: "pencil")
            }
            Section(label: "It never") {
                line("Changes or deletes a logged set", symbol: "lock")
                line("Makes a draft live without your OK", symbol: "lock")
                line("Sees health data you didn't share", symbol: "lock")
            }
            Section(label: "How it connects") {
                LabeledContent("Address") {
                    Text(verbatim: AIClient.serverAddress).font(.footnote.monospaced())
                }
                LabeledContent("Sign-in", value: String(localized: "OAuth, approved by you"))
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Topset and AI")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func line(_ text: LocalizedStringKey, symbol: String) -> some View {
        SettingsLabel(text, symbol: symbol)
    }
}
