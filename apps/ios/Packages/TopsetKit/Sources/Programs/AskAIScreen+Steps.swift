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
            Text(verbatim: choice.selected == nil ? String(localized: "Connect your AI first") : topic.title)
                .font(.topsetTitle1).foregroundStyle(Palette.ink).textCase(nil)
            Text(verbatim: Self.intro(choice, topic: topic))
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
                String(localized: "\(client.name) reads your workouts, bests and RPE from Topset."))
            step(3, topic.arrives.title, topic.arrives.detail)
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
                2, topic.askStep,
                String(localized: "It reads your past workouts, bests and RPE through Topset."))
            step(3, topic.arrives.title, topic.arrives.detail)
        } header: {
            titleHeader(choice)
        } footer: {
            // The button connects, so the prompt is copied from here for
            // later, or for an AI already connected somewhere else.
            Button("Copy the prompt for later", glyph: "doc.on.doc", action: copy)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.accentText)
                .padding(.top, Space.s1)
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

    static func intro(_ choice: AskAIChoice, topic: AskTopic = .newProgram) -> String {
        guard let client = choice.selected else {
            return String(localized: "Connect the AI you already use, and it drafts programs from your Topset history.")
        }
        let who = choice.entries.count == 1 ? client.name : String(localized: "your AI")
        if case .session = topic {
            return String(localized: "\(who) suggests lifts from your training. You log them here as you go.")
        }
        if topic != .newProgram {
            return String(localized: "Tell \(who) what's going on. The change comes back here for you to review.")
        }
        if choice.entries.count == 1 {
            return String(
                localized: "\(client.name) drafts a program from your training. You review it here before it starts.")
        }
        return String(localized: "Your AI drafts a program from your training. You review it here before it starts.")
    }

    static func firstStepTitle(_ client: AIClient) -> String {
        client.askStyle == .copyOnly
            ? String(localized: "Ask in \(client.name)") : String(localized: "Ask \(client.name)")
    }

    static func firstStepDetail(_ client: AIClient) -> String {
        switch client.askStyle {
        case .prefilled:
            String(localized: "\(client.name) opens with a prompt already typed in. Add your own words, then send.")
        case .copyAndOpen:
            String(localized: "\(client.name) opens and the prompt is copied. Paste it, add your own words, then send.")
        case .copyOnly:
            String(localized: "Paste the prompt in \(client.name) on your computer. Add your own words, then send.")
        }
    }

    /// What's typed into the chat for this topic.
    var prompt: String {
        let goal =
            switch athlete?.goal ?? .general {
            case .strength: "strength"
            case .muscle: "muscle"
            case .general: "general fitness"
            }
        return topic.prompt(goal: goal)
    }
}
