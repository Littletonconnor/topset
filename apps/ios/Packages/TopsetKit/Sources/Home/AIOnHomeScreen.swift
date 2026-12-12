import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import UIKit

/// Your AI on Home: when the lifter's AI checks in, how to schedule that in
/// the AI's own app, and the topics they have silenced, each can be allowed
/// again. Topset never runs a model; the AI's app wakes it.
struct AIOnHomeScreen: View {
    let cadences: [HomeLayoutRecord.Cadence]
    let onSet: (HomeLayoutRecord.Cadence, Bool) -> Void
    @Query(sort: \InsightBlock.subject) private var blocks: [InsightBlock]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    var body: some View {
        NavigationStack {
            Form {
                cadenceSection
                promptSection
                blocksSection
            }
            .navigationTitle("Your AI on Home")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    private var cadenceSection: some View {
        Section {
            ForEach(HomeLayoutRecord.Cadence.allCases, id: \.self) { cadence in
                Toggle(cadence.title, isOn: Binding(get: { cadences.contains(cadence) }, set: { onSet(cadence, $0) }))
            }
        } header: {
            Text("When your AI checks in")
        } footer: {
            Text("Your AI looks at Home only at these times, and posts only when it finds something new.")
        }
    }

    private var promptSection: some View {
        Section {
            Button(copied ? "Copied" : "Copy the daily check-in prompt", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = Self.prompt
                copied = true
            }
        } footer: {
            Text("Paste it into a scheduled task in Claude or ChatGPT, set to run each morning.")
        }
    }

    private var blocksSection: some View {
        Section("Topics you silenced") {
            if blocks.isEmpty {
                Text("None. Dismiss a finding to stop that topic for 28 days.").foregroundStyle(Palette.ink2)
            }
            ForEach(blocks) { block in
                HStack {
                    VStack(alignment: .leading) {
                        Text(block.subject.replacingOccurrences(of: "-", with: " ").capitalized)
                        Text(
                            block.until.map { "Until \($0.formatted(.dateTime.month().day()))" }
                                ?? "Until you add it back"
                        )
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    Spacer()
                    Button("Allow again") { HomeBoard(context: context).lift(block) }
                }
            }
        }
    }

    /// The `home_check` prompt, for the AI's own scheduler.
    static let prompt =
        "Use the Topset home_check prompt: read get_home_context, and if anything is due, post or update one finding on my Home."
}

extension HomeLayoutRecord.Cadence {
    var title: String {
        switch self {
        case .beforeTraining: String(localized: "Before training")
        case .afterTraining: String(localized: "After training")
        case .weekly: String(localized: "Weekly")
        case .monthly: String(localized: "Monthly")
        case .endOfBlock: String(localized: "End of a block")
        }
    }
}
