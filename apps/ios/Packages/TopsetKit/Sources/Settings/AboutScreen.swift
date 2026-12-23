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
                        .background(Palette.bg, in: .rect(cornerRadius: Radius.xl, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                                .strokeBorder(Palette.fillControlStrong, lineWidth: 1)
                        }
                        .environment(\.colorScheme, .dark)
                        .padding(.bottom, Space.s1)
                    Text(verbatim: "Topset").font(.topsetTitle2).foregroundStyle(Palette.ink)
                    Text("Log the set. Know what's next.").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    Text(verbatim: "Version \(version)").font(.caption).monospacedDigit().foregroundStyle(Palette.ink2)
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
            Section {
            } footer: {
                Text(
                    "The AI you already use connects to Topset to read your training and propose changes. You decide what goes live."
                )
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
