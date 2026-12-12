import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Ask your AI's title, steps and words for each app and each number of
/// connections.
extension AskAIScreen {
    /// The title and what the sheet is for, over the first section. Over the
    /// Ask in list it ends with that list's label.
    func titleHeader(_ choice: AskAIChoice, label: LocalizedStringKey? = nil) -> some View {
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

    func stepsSection(_ client: AIClient, choice: AskAIChoice) -> some View {
        Section {
            step(1, Self.firstStepTitle(client), Self.firstStepDetail(client))
            step(
                2, String(localized: "It reads your history"),
                String(localized: "Through its Topset connection \(client.name) sees your workouts, bests and RPE.")
                    + " " + String(localized: "Nothing else."))
            step(
                3, String(localized: "A draft shows up here"),
                String(localized: "Review the whole plan, edit anything, then accept. Until then nothing changes."))
        } header: {
            if choice.entries.count <= 1 { titleHeader(choice) }
        }
    }

    func connectSteps(_ choice: AskAIChoice) -> some View {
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

    func step(_ number: Int, _ title: String, _ detail: String) -> some View {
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

    /// "Ask ChatGPT"; "Copy prompt and open Gemini".
    static func askTitle(_ client: AIClient) -> String {
        switch client.askStyle {
        case .prefilled: String(localized: "Ask \(client.name)")
        case .copyAndOpen: String(localized: "Copy prompt and open \(client.name)")
        case .copyOnly: String(localized: "Copy prompt")
        }
    }

    static func intro(_ choice: AskAIChoice) -> String {
        let lead = String(localized: "There's no chatbot in this app.")
        guard let client = choice.selected else {
            return lead + " "
                + String(localized: "The AI you already use builds the program, once it can read your Topset history.")
        }
        if choice.entries.count == 1 {
            return lead + " " + String(localized: "You talk to \(client.name), and it builds the program here.")
        }
        return lead + " " + String(localized: "You talk to the AI you already use, and it builds the program here.")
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
    var prompt: String {
        let goal =
            switch athlete?.goal ?? .general {
            case .strength: "strength"
            case .muscle: "muscle"
            case .general: "general fitness"
            }
        return "Using my Topset history, build me an 8-week program for \(goal), 4 days a week, about an hour each. "
            + "Keep the lifts I'm progressing on."
    }
}
