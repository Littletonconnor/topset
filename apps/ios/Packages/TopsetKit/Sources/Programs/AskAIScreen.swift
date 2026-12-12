import DesignSystem
import Foundation
import Store
import SwiftUI
import Training
import UIKit

/// Ask your AI: there is no chatbot in Topset. You ask the AI you already use,
/// it reads your history through its Topset connection, and its program
/// arrives here as a draft to review.
struct AskAIScreen: View {
    let athlete: Athlete?

    @Environment(\.openURL) private var openURL
    @State private var copied = 0

    var body: some View {
        List {
            stepsSection
            promptSection
            Section {
                Button("Open ChatGPT", systemImage: "arrow.up.forward.app") { open("https://chatgpt.com/?q=") }
                    .listRowBackground(Palette.surface1)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Ask your AI")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: copied)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Open Claude", systemImage: "arrow.up.forward.app") { open("https://claude.ai/new?q=") }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private var stepsSection: some View {
        Section {
            step(
                1, "Ask in Claude or ChatGPT",
                "Use the prompt below, or say it your own way. Mention your goal, days and any injuries.")
            step(
                2, "It reads your history",
                "Through its Topset connection it sees your past workouts, bests and RPE. Nothing else.")
            step(
                3, "A draft shows up here",
                "Review the whole plan, edit anything, then accept. Until then nothing changes.")
        } header: {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("Have your AI build it").font(.topsetTitle1).foregroundStyle(Palette.ink).textCase(nil)
                Text(
                    "There's no chatbot in this app. You talk to the AI you already use, and it builds the program here."
                )
                .font(.topsetFootnote).foregroundStyle(Palette.ink2).textCase(nil)
            }
            .padding(.bottom, Space.s2)
            .listRowInsets(EdgeInsets())
        }
    }

    private var promptSection: some View {
        Section {
            Text(verbatim: "“\(prompt)”")
                .font(.topsetBody)
                .foregroundStyle(Palette.ink)
                .textSelection(.enabled)
                .listRowBackground(Palette.surface1)
            Button("Copy prompt", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = prompt
                copied += 1
            }
            .listRowBackground(Palette.surface1)
        } header: {
            SectionLabel("Suggested prompt")
        } footer: {
            Text("Your AI needs its Topset connection to read your history.")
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

    private func open(_ base: String) {
        UIPasteboard.general.string = prompt
        let query = prompt.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: base + query) { openURL(url) }
    }

    private func step(_ number: Int, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            Text(verbatim: "\(number)")
                .font(.topsetHeadline)
                .foregroundStyle(Palette.onAccent)
                .frame(width: 28, height: 28)
                .background(Palette.accent, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .padding(.vertical, Space.s1)
        .listRowBackground(Palette.surface1)
        .accessibilityElement(children: .combine)
    }
}
