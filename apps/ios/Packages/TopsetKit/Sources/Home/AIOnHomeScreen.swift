import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import UIKit

/// Your AI on Home: set up the daily check-in in the lifter's own AI app, what
/// it looks for, and the topics they silenced. Topset never runs a model: the
/// AI's app runs the check-in each morning, Topset says what's due from the
/// switches here, and the AI posts only when something is.
struct AIOnHomeScreen: View {
    let cadences: [HomeLayoutRecord.Cadence]
    let onSet: (HomeLayoutRecord.Cadence, Bool) -> Void
    /// Closes the sheet and opens Connect your AI.
    let onConnect: () -> Void

    @Query(sort: \InsightBlock.subject) var blocks: [InsightBlock]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    /// Shared with Ask your AI, so one pick serves both.
    @AppStorage("askAI.client") private var remembered: String?
    @Environment(\.modelContext) var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var choice = AskAIChoice(connections: [], remembered: nil)
    @State private var copies = 0
    @State private var showsCopied = false
    var body: some View {
        NavigationStack {
            Form {
                if choice.entries.count > 1 { picker }
                if let client = choice.selected {
                    setupSection(client)
                } else {
                    connectSection
                }
                cadenceSection(who: choice.selected?.name ?? String(localized: "your AI"))
                blocksSection
            }
            .navigationTitle("Your AI on Today")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
            }
            .safeAreaBar(edge: .bottom) {
                actionButton
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
        .cue(.success, trigger: copies)
        .onChange(of: connections, initial: true) { updateChoice() }
        .onChange(of: remembered) { updateChoice() }
        .task(id: copies) {
            guard copies > 0 else { return }
            showsCopied = true
            try? await Task.sleep(for: .seconds(2))
            showsCopied = false
        }
    }

    // MARK: Sections

    private var picker: some View {
        Section("Set up in") {
            ForEach(choice.entries) { entry in
                Button {
                    remembered = entry.client.rawValue
                } label: {
                    HStack(spacing: Space.s3) {
                        AIMark(client: entry.client.rawValue, size: 30)
                        Text(verbatim: entry.client.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Spacer(minLength: 0)
                        if entry.client == choice.selected {
                            Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.accentText)
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(entry.client == choice.selected ? .isSelected : [])
            }
        }
    }

    private func setupSection(_ client: AIClient) -> some View {
        Section {
            ForEach(Array(client.homeCheckSteps.enumerated()), id: \.offset) { index, step in
                stepRow(index + 1, step.title, step.detail)
            }
            Button(action: copy) {
                Label(
                    showsCopied ? String(localized: "Copied") : String(localized: "Copy the check-in instead"),
                    systemImage: showsCopied ? "checkmark" : "doc.on.doc")
            }
            .foregroundStyle(Palette.accentText)
            .contentTransition(.symbolEffect(.replace))
            .accessibilityHint("Copies what to paste into \(client.name)")
        } header: {
            intro(Self.intro(client), client: client)
        } footer: {
            Text(verbatim: Self.needs(client))
        }
    }

    private var connectSection: some View {
        Section {
            stepRow(
                1, String(localized: "Connect your AI"), String(localized: "Claude, ChatGPT, Gemini or another app."))
            stepRow(
                2, String(localized: "Set up the check-in"),
                String(localized: "It runs each morning in your AI."))
        } header: {
            intro(String(localized: "Your AI checks Topset each morning and posts here when something's new."))
        }
    }

    private func cadenceSection(who: String) -> some View {
        Section {
            ForEach(HomeLayoutRecord.Cadence.allCases, id: \.self) { cadence in
                Toggle(isOn: Binding(get: { cadences.contains(cadence) }, set: { onSet(cadence, $0) })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: cadence.title)
                        Text(verbatim: cadence.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            }
        } header: {
            SectionLabel("What \(who) looks at")
        }
    }

    @ViewBuilder
    private var actionButton: some View {
        if let client = choice.selected {
            PrimaryButton(client.homeCheckButtonTitle, detail: nil) { setUp(client) }
                .leading(AIMark(client: client.rawValue, size: 24))
        } else {
            PrimaryButton("Connect your AI", systemImage: "link", action: onConnect)
        }
    }

    // MARK: Actions

    private func updateChoice() {
        choice = AskAIChoice(connections: connections, remembered: remembered)
    }

    /// Copies the words in case the app drops them, then opens the app.
    private func setUp(_ client: AIClient) {
        copy()
        if let url = client.homeCheckURL { openURL(url) }
    }

    private func copy() {
        UIPasteboard.general.string = choice.selected?.homeCheckSetupPrompt ?? AIClient.homeCheckTask
        copies += 1
    }

    /// What the lifter's AI app needs to run the check-in, under its steps.
    static func needs(_ client: AIClient) -> String {
        switch client {
        case .claude: String(localized: "Scheduled tasks in Claude need a Pro plan or higher.")
        case .chatgpt: String(localized: "Scheduled tasks in ChatGPT need a paid plan.")
        case .gemini: String(localized: "In Gemini, ask for a check-in in a chat.")
        case .cursor, .other: String(localized: "Any app with scheduled tasks and connectors can run it.")
        }
    }
}
