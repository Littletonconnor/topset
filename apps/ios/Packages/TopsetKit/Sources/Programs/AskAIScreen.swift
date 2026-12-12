import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training
import UIKit

/// Ask your AI: there is no chatbot in Topset. You ask the AI you already use,
/// it reads your history through its Topset connection, and its program
/// arrives here as a draft to review. The sheet names the AIs you connected:
/// none points to connecting one, one is asked by name, and with several an
/// Ask in list picks which.
struct AskAIScreen: View {
    let athlete: Athlete?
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

    /// The title and what the sheet is for, over the first section. Over the
    /// Ask in list it ends with that list's label.
    private func titleHeader(_ choice: AskAIChoice, label: LocalizedStringKey? = nil) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(choice.selected == nil ? "Connect your AI first" : "Have your AI build it")
                .font(.topsetTitle1).foregroundStyle(Palette.ink).textCase(nil)
            Text(verbatim: Self.intro(choice))
                .font(.topsetFootnote).foregroundStyle(Palette.ink2).textCase(nil)
                .padding(.bottom, Space.s2)
            if let label { SectionLabel(label) }
        }
        .listRowInsets(EdgeInsets())
    }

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
                            Text(verbatim: AskAIChoice.detail(entry))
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

    private func stepsSection(_ client: AIClient, choice: AskAIChoice) -> some View {
        Section {
            step(1, Self.firstStepTitle(client), Self.firstStepDetail(client))
            step(
                2, String(localized: "It reads your history"),
                String(
                    localized:
                        "Through its Topset connection \(client.name) sees your past workouts, bests and RPE. Nothing else."
                ))
            step(
                3, String(localized: "A draft shows up here"),
                String(localized: "Review the whole plan, edit anything, then accept. Until then nothing changes."))
        } header: {
            if choice.entries.count <= 1 { titleHeader(choice) }
        }
    }

    private func connectSteps(_ choice: AskAIChoice) -> some View {
        Section {
            step(
                1, String(localized: "Connect your AI"),
                String(localized: "Claude, ChatGPT, Gemini or any app that supports MCP. It takes about a minute."))
            step(
                2, String(localized: "Ask it for a program"),
                String(localized: "It reads your past workouts, bests and RPE through Topset."))
            step(
                3, String(localized: "A draft shows up here"),
                String(localized: "Review the whole plan, edit anything, then accept. Until then nothing changes."))
        } header: {
            titleHeader(choice)
        }
    }

    private func promptSection(connected: Bool) -> some View {
        Section {
            Text(verbatim: "“\(prompt)”")
                .font(.topsetBody)
                .foregroundStyle(Palette.ink)
                .textSelection(.enabled)
                .listRowBackground(Palette.surface1)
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

    // MARK: Words

    /// "Ask ChatGPT"; "Copy prompt and open Gemini".
    static func askTitle(_ client: AIClient) -> String {
        switch client.askStyle {
        case .prefilled: String(localized: "Ask \(client.name)")
        case .copyAndOpen: String(localized: "Copy prompt and open \(client.name)")
        case .copyOnly: String(localized: "Copy prompt")
        }
    }

    static func intro(_ choice: AskAIChoice) -> String {
        if choice.selected == nil {
            return String(
                localized:
                    "There's no chatbot in this app. The AI you already use builds the program, once it can read your Topset history."
            )
        }
        if choice.entries.count == 1, let client = choice.selected {
            return String(
                localized: "There's no chatbot in this app. You talk to \(client.name), and it builds the program here.")
        }
        return String(
            localized: "There's no chatbot in this app. You talk to the AI you already use, and it builds the program here.")
    }

    static func firstStepTitle(_ client: AIClient) -> String {
        client.askStyle == .copyOnly
            ? String(localized: "Ask in \(client.name)") : String(localized: "Ask \(client.name)")
    }

    static func firstStepDetail(_ client: AIClient) -> String {
        switch client.askStyle {
        case .prefilled:
            String(localized: "\(client.name) opens with the prompt below typed in. Change anything, then send.")
        case .copyAndOpen:
            String(localized: "\(client.name) opens and the prompt is copied. Paste it, change anything, then send.")
        case .copyOnly:
            String(localized: "Paste the prompt in \(client.name) on your computer. Change anything, then send.")
        }
    }

    /// "Using my Topset history, build me an 8-week program for muscle, 4 days a week…"
    private var prompt: String {
        let goal =
            switch athlete?.goal ?? .general {
            case .strength: "strength"
            case .muscle: "muscle"
            case .general: "general fitness"
            }
        return "Using my Topset history, build me an 8-week program for \(goal), 4 days a week, about an hour each. "
            + "Keep the lifts I'm progressing on."
    }

    private func step(_ number: Int, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            Text(verbatim: "\(number)")
                .font(.topsetHeadline)
                .foregroundStyle(Palette.onAccent)
                .frame(width: 28, height: 28)
                .background(Palette.accent, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .padding(.vertical, Space.s1)
        .listRowBackground(Palette.surface1)
        .accessibilityElement(children: .combine)
    }
}
