import DesignSystem
import Store
import SwiftUI

/// How check-ins work, behind the info button on Your AI on Home: what runs
/// where, what the switches change, and what each app needs.
struct HomeCheckInfo: View {
    let client: AIClient?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    ForEach(Self.paragraphs(for: client), id: \.self) { paragraph in
                        Text(verbatim: paragraph).font(.topsetBody).foregroundStyle(Palette.ink)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.s4)
            }
            .background(Palette.bg)
            .navigationTitle("How check-ins work")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }

    /// Answer first, then the switches, then what the app needs.
    static func paragraphs(for client: AIClient?) -> [String] {
        let who = client?.name ?? String(localized: "your AI")
        let needs: String =
            switch client {
            case .claude?: String(localized: "Scheduled tasks in Claude need a Pro plan or higher.")
            case .chatgpt?: String(localized: "Scheduled tasks in ChatGPT need a paid plan.")
            case .gemini?:
                String(localized: "In Gemini, ask for a check-in in a chat.")
            case .cursor?, .other?, nil:
                String(localized: "Any app with scheduled tasks and connectors can run it.")
            }
        return [
            String(
                localized:
                    "Each morning \(who) asks Topset what's due. When something new shows in your numbers, it posts one finding on Home."
            ),
            String(
                localized:
                    "The switches set what's due. Turn one off and \(who) skips it."
            ),
            String(localized: "It runs in \(who), on your plan. Change its time or stop it there.") + " "
                + needs,
        ]
    }
}
