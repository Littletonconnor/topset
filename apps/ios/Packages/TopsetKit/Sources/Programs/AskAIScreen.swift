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
/// new program, or a change to a day, an exercise or the program, which stands
/// in the sky at the top. The button names the AI you connected: none points to
/// connecting one, one is asked by name, and with several an Ask in list picks
/// which. The button carries the prompt: it opens the AI
/// with it typed in, or copies it where the AI can't take it in a link.
struct AskAIScreen: View {
    let athlete: Athlete?
    var topic: AskTopic = .newProgram
    /// Opens the same page for a coach's program; nil when that isn't on offer.
    var onCoach: (() -> Void)?
    /// Closes the sheet and opens Connect your AI.
    let onConnect: () -> Void

    @Environment(\.openURL) private var openURL
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @AppStorage("askAI.client") private var remembered: String?
    @State private var copied = 0
    /// Worked out when the connections or the pick change, never in `body`.
    @State private var choice = AskAIChoice(connections: [], remembered: nil)
    /// A new program's Your block answers, filled in from the profile on first show.
    @State private var block: BlockChoices?

    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The day, the lift or the program it is about, read once as the sheet opens.
    @State private var sky: AskSky?

    var body: some View {
        let sky = sky ?? AskSky(topic)
        let light = TrailLight(at: skyTime ?? .now)
        SkyPage(title: topic.title, light: light, spacing: Space.s5) { place in
            SkyHeader(sky.picture, place: place, light: light) {
                SkyWords(eyebrow: sky.eyebrow, title: topic.title)
            } ground: {
            }
        } rest: {
            if topic == .newProgram, choice.selected != nil {
                BlockSection(
                    block: Binding(get: { block ?? BlockChoices(athlete: athlete) }, set: { block = $0 }),
                    experience: athlete?.experience ?? .intermediate)
            }
            steps
            if choice.entries.count > 1 { picker }
            if let onCoach {
                PageRows {
                    Button(action: onCoach) { PageLink("Bring in a coach's program") }
                }
            }
        }
        .cue(.success, trigger: copied)
        .onChange(of: connections, initial: true) { updateChoice() }
        .onChange(of: remembered) { updateChoice() }
        .onChange(of: topic, initial: true) {
            self.sky = AskSky(topic, in: context)
            if block == nil { block = BlockChoices(athlete: athlete) }
        }
        .presentationDetents(detents)
        .safeAreaBar(edge: .bottom) {
            actionButton(choice.selected)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    /// As tall as a two-line title over its picture, the steps and the button, so the workout or the program stays in view behind a short ask.
    private var detents: Set<PresentationDetent> {
        let isShort = topic != .newProgram && topic != .coachProgram && choice.entries.count <= 1
        return isShort && !typeSize.isAccessibilitySize
            ? [.height(choice.selected == nil ? 690 : 640), .large] : [.large]
    }

    // MARK: Parts

    private var steps: some View {
        VStack(spacing: 0) {
            ForEach(Array(topic.steps(choice.selected).enumerated()), id: \.element.id) { index, step in
                if index > 0 { PageRow.divider }
                HStack(alignment: .top, spacing: Space.s3) {
                    StepNumber(index + 1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: step.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text(verbatim: step.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.s4)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    /// One row per connected app; the checkmark is the one asked.
    private var picker: some View {
        TitledSection("Ask in") {
            PageRows {
                ForEach(choice.entries) { entry in
                    Button {
                        remembered = entry.client.rawValue
                    } label: {
                        HStack(spacing: Space.s3) {
                            AIMark(client: entry.client.rawValue, size: 30)
                            Text(verbatim: entry.client.name).frame(maxWidth: .infinity, alignment: .leading)
                            if entry.client == choice.selected {
                                Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.accentText)
                            }
                        }
                        .contentShape(.rect)
                    }
                    .accessibilityAddTraits(entry.client == choice.selected ? .isSelected : [])
                }
            }
        }
        .cue(.selection, trigger: remembered)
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

    /// "Ask ChatGPT"; "Copy prompt and open Gemini".
    static func askTitle(_ client: AIClient) -> String {
        switch client.askStyle {
        case .prefilled: String(localized: "Ask \(client.name)")
        case .copyAndOpen: String(localized: "Copy prompt and open \(client.name)")
        case .copyOnly: String(localized: "Copy prompt")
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

    /// What's typed into the chat for this topic, with Your block for a new program.
    var prompt: String { topic.prompt(ProgramAsk(athlete: athlete, block: block)) }

    func copy() {
        UIPasteboard.general.string = prompt
        copied += 1
    }
}
