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
            SceneSection(
                SceneCard(
                    "deadlift", title: Text("Log the set. Know what's next."),
                    detail: Text(verbatim: "Topset \(version)")
                ) {
                    StackMark(size: 32)
                        .frame(width: 56, height: 56)
                        .background(Palette.bg, in: .rect(cornerRadius: Radius.md, style: .continuous))
                        .environment(\.colorScheme, .dark)
                })
            Section {
                NavigationLink {
                    HowAIWorksScreen()
                } label: {
                    SettingsLabel(
                        "Topset and AI", detail: "What your AI reads, proposes and never does", symbol: "sparkles")
                }
            }
            replaySection
            Section {
                Link(destination: Self.privacyURL) { linkRow("Privacy") }
                Link(destination: Self.termsURL) { linkRow("Terms") }
                NavigationLink("Acknowledgements") { AcknowledgementsScreen() }
            }
            testCrash
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("About Topset")
        .navigationBarTitleDisplayMode(.inline)
    }

    static let privacyURL = Backend.production?.privacy ?? URL(fileURLWithPath: "/")
    static let termsURL = Backend.production?.terms ?? URL(fileURLWithPath: "/")
    static let supportURL = Backend.production?.support ?? URL(fileURLWithPath: "/")

    private func linkRow(_ title: LocalizedStringKey) -> some View {
        HStack {
            Text(title).foregroundStyle(Palette.ink)
            Spacer(minLength: 0)
            Chevron()
        }
        .contentShape(.rect)
    }

    /// Show the welcome again, asking first on the button itself.
    private var replaySection: some View {
        Section {
            Button("Show the welcome again") { confirmingReplay = true }
                .fontWeight(.semibold)
                .foregroundStyle(Palette.accentText)
                .confirmationDialog(
                    "Show the welcome again?", isPresented: $confirmingReplay, titleVisibility: .visible
                ) {
                    Button("Show setup") {
                        // They have had the guide, so setup ends on Today as before.
                        GuideProgress().markSeen()
                        Profile(context: context).replaySetup(for: athlete)
                    }
                } message: {
                    Text("Setup opens with your answers filled in. Your training stays.")
                }
        } footer: {
            Text("Setup opens with your answers filled in. Your training stays.")
        }
    }

    /// TestFlight builds only: proves a crash reaches the report, with Topset's file and line.
    @ViewBuilder private var testCrash: some View {
        if Diagnostics.canCrashForTest {
            Section {
                Button("Send a test crash", role: .destructive) { confirmingCrash = true }
                    .confirmationDialog(
                        "Close Topset with a test crash?", isPresented: $confirmingCrash, titleVisibility: .visible
                    ) {
                        Button("Crash now", role: .destructive) { Diagnostics.crashForTest() }
                    } message: {
                        Text("Nothing is lost. Open Topset again to send the report.")
                    }
            } footer: {
                Text("TestFlight builds only. Topset closes at once, and the report is sent when you open it again.")
            }
        }
    }
}

/// The open-source code Topset is built with, and its licences.
private struct AcknowledgementsScreen: View {
    private let packages: [(name: String, licence: String)] = [
        ("Swift OpenAPI Runtime", "Apache License 2.0"),
        ("Swift HTTP Types", "Apache License 2.0"),
        ("Sentry Cocoa SDK", "MIT License"),
    ]

    var body: some View {
        Form {
            SceneSection(
                SceneCard(
                    "clean-and-jerk", title: Text("Lifted by others too"),
                    detail: Text("The open source work Topset is built on.")))
            Section {
                ForEach(packages, id: \.name) { package in
                    LabeledContent(package.name, value: package.licence)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Acknowledgements")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// What a connected AI can and can't do, in plain words.
private struct HowAIWorksScreen: View {
    var body: some View {
        Form {
            SceneSection(
                SceneCard(
                    "barbell-row", title: Text("You decide what goes live"),
                    detail: Text("The AI you already use reads your training and proposes changes.")))
            Section(label: "It reads") {
                line("Workouts, sets and notes", symbol: "list.bullet")
                line("Programs and their versions", symbol: "chart.bar.doc.horizontal")
                line("Health data, only if you allow it", symbol: "heart")
            }
            Section(label: "It proposes") {
                line("New programs, as drafts", symbol: "square.and.pencil")
                line("Changes to a program or today's workout", symbol: "slider.horizontal.3")
                line("Notes and check-ins", symbol: "pencil")
            }
            Section(label: "It never") {
                line("Changes or deletes a logged set", symbol: "lock")
                line("Makes a program live without your OK", symbol: "lock")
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
