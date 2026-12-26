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
        VStack(alignment: .leading, spacing: Space.s3) {
            SceneCard(
                topic.liftID,
                title: Text(
                    verbatim: choice.selected == nil ? String(localized: "Connect your AI first") : topic.title),
                detail: Text(verbatim: Self.intro(choice, topic: topic))
            ) {
                if let client = choice.selected { AIMark(client: client.rawValue, size: 40) }
            }
            if let label { SectionLabel(label) }
        }
        // The list's own gap is for a line of text: a card needs the same room as between cards.
        .padding(.bottom, label == nil ? Space.s3 : 0)
        .listRowInsets(EdgeInsets())
    }

    func stepsSection(_ client: AIClient, choice: AskAIChoice) -> some View {
        Section {
            step(1, Self.firstStepTitle(client), Self.firstStepDetail(client, topic: topic))
            if topic == .coachProgram {
                step(2, String(localized: "It keeps what your coach wrote"), Self.coachDetail)
            } else {
                step(
                    2, String(localized: "It reads your history"),
                    String(localized: "\(client.name) reads your workouts, your bests and how hard each set was."))
            }
            step(3, topic.arrives.title, topic.arrives.detail)
        } header: {
            if choice.entries.count <= 1, topic != .newProgram { titleHeader(choice) }
        }
    }

    /// With none connected, only what asking does; the choices for a new program come once there is an AI to ask.
    func connectSteps(_ choice: AskAIChoice) -> some View {
        Section {
            step(
                1, String(localized: "Connect your AI"),
                String(localized: "Claude, ChatGPT, Gemini and other AI apps."))
            step(
                2, topic.askStep,
                topic == .coachProgram
                    ? Self.coachDetail
                    : String(localized: "It reads your past workouts, your bests and how hard each set was."))
            step(3, topic.arrives.title, topic.arrives.detail)
        } header: {
            titleHeader(choice)
        }
    }

    func step(_ number: Int, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            StepNumber(number)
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
            if topic == .coachProgram {
                return String(localized: "Connect the AI you already use, and it writes the program in for you.")
            }
            return String(localized: "Connect the AI you already use, and it drafts programs from your Topset history.")
        }
        let who = choice.entries.count == 1 ? client.name : String(localized: "your AI")
        if case .session = topic {
            return String(localized: "\(who) suggests lifts from your training. You log them here as you go.")
        }
        if topic == .coachProgram {
            return String(localized: "Paste it or attach a photo. \(who) writes it in, for you to review.")
        }
        if topic != .newProgram {
            return String(localized: "Tell \(who) what's going on. The change comes back here for you to review.")
        }
        let builder = choice.entries.count == 1 ? client.name : String(localized: "Your AI")
        return String(
            localized: "Pick what this program is for. \(builder) builds it from your training, for you to review.")
    }

    static func firstStepTitle(_ client: AIClient) -> String {
        client.askStyle == .copyOnly
            ? String(localized: "Ask in \(client.name)") : String(localized: "Ask \(client.name)")
    }

    /// What the AI does with a coach's program, connected or not.
    private static var coachDetail: String {
        String(localized: "The same lifts, sets and reps, week by week. It asks about anything it can't read.")
    }

    static func firstStepDetail(_ client: AIClient, topic: AskTopic = .newProgram) -> String {
        if topic == .coachProgram { return coachStepDetail(client) }
        return switch client.askStyle {
        case .prefilled:
            String(localized: "\(client.name) opens with a prompt already typed in. Add your own words, then send.")
        case .copyAndOpen:
            String(localized: "\(client.name) opens and the prompt is copied. Paste it, add your own words, then send.")
        case .copyOnly:
            String(localized: "Paste the prompt in \(client.name) on your computer. Add your own words, then send.")
        }
    }
    private static func coachStepDetail(_ client: AIClient) -> String {
        switch client.askStyle {
        case .prefilled:
            String(
                localized: "\(client.name) opens with a prompt typed in. Add the program or a photo of it, then send.")
        case .copyAndOpen:
            String(
                localized:
                    "\(client.name) opens and the prompt is copied. Paste it, add the program or a photo, then send."
            )
        case .copyOnly:
            String(localized: "Paste the prompt in \(client.name) on your computer. Add the program, then send.")
        }
    }
}
