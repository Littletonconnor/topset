import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training
import UIKit

/// Ask your AI: there is no chatbot in Topset. You ask the AI you already use,
/// it reads your history through its Topset connection, and its program or
/// change arrives here as a draft to review. The topic says what to ask for: a
/// new program, or a change to a day, an exercise or the program. The sheet
/// names the AIs you connected:
/// none points to connecting one, one is asked by name, and with several an
/// Ask in list picks which.
struct AskAIScreen: View {
    let athlete: Athlete?
    var topic: AskTopic = .newProgram
    /// Closes the sheet and opens Connect your AI.
    let onConnect: () -> Void

    @Environment(\.openURL) private var openURL
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @AppStorage("askAI.client") private var remembered: String?
    @State private var copied = 0
    /// Worked out when the connections or the pick change, never in `body`.
    @State private var choice = AskAIChoice(connections: [], remembered: nil)

    var body: some View {
        List {
            if choice.entries.count > 1 { picker(choice) }
            if let client = choice.selected {
                stepsSection(client, choice: choice)
            } else {
                connectSteps(choice)
            }
            promptSection(connected: choice.selected != nil)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Ask your AI")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: copied)
        .onChange(of: connections, initial: true) { updateChoice() }
        .onChange(of: remembered) { updateChoice() }
        .safeAreaBar(edge: .bottom) {
            actionButton(choice.selected)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    // MARK: Sections

    /// One row per connected app; the checkmark is the one asked.
    private func picker(_ choice: AskAIChoice) -> some View {
        Section {
            ForEach(choice.entries) { entry in
                Button {
                    remembered = entry.client.rawValue
                } label: {
                    HStack(spacing: Space.s3) {
                        AIMark(client: entry.client.rawValue, size: 30)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: entry.client.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            Text(verbatim: entry.detail)
                                .font(.topsetFootnote)
                                .foregroundStyle(Palette.ink2)
                        }
                        Spacer(minLength: 0)
                        if entry.client == choice.selected {
                            Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.accentText)
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .listRowBackground(Palette.surface1)
                .accessibilityAddTraits(entry.client == choice.selected ? .isSelected : [])
            }
        } header: {
            titleHeader(choice, label: "Ask in")
        } footer: {
            Text("Topset remembers your pick.")
        }
        .sensoryFeedback(.selection, trigger: remembered)
    }

    private func promptSection(connected: Bool) -> some View {
        Section {
            if topic == .newProgram {
                Text(verbatim: "“\(prompt)”")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                    .textSelection(.enabled)
                    .listRowBackground(Palette.surface1)
            } else {
                // A change prompt carries ids and tool names for the AI: there
                // to read, folded away so the sheet stays about the lifter.
                DisclosureGroup {
                    Text(verbatim: prompt)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .textSelection(.enabled)
                } label: {
                    Text(verbatim: topic.promptSummary)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink)
                }
                .listRowBackground(Palette.surface1)
            }
            Button("Copy prompt", systemImage: "doc.on.doc", action: copy)
                .listRowBackground(Palette.surface1)
        } header: {
            SectionLabel("Suggested prompt")
        } footer: {
            if !connected {
                Text("Copy it now, or find it here again once you're connected.")
            }
        }
    }

    // MARK: The button

    @ViewBuilder
    private func actionButton(_ client: AIClient?) -> some View {
        if let client {
            switch client.askStyle {
            case .prefilled, .copyAndOpen:
                PrimaryButton(Self.askTitle(client), detail: nil) { ask(client) }
                    .leading(AIMark(client: client.rawValue, size: 24))
            case .copyOnly:
                PrimaryButton("Copy prompt", systemImage: "doc.on.doc", action: copy)
            }
        } else {
            PrimaryButton("Connect your AI", systemImage: "link", action: onConnect)
        }
    }

    private func updateChoice() {
        choice = AskAIChoice(connections: connections, remembered: remembered)
    }

    /// Copies the prompt in case the app drops it, then opens the app.
    private func ask(_ client: AIClient) {
        copy()
        if let url = client.askURL(prompt: prompt) { openURL(url) }
    }

    private func copy() {
        UIPasteboard.general.string = prompt
        copied += 1
    }
}
