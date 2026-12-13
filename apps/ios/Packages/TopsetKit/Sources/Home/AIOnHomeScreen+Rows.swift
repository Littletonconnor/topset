import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Your AI on Home's rows: the numbered steps, the silenced topics, and what
/// each switch looks at.
extension AIOnHomeScreen {
    var blocksSection: some View {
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

    // MARK: Pieces

    func intro(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.topsetCallout)
            .foregroundStyle(Palette.ink2)
            .textCase(nil)
            .padding(.bottom, Space.s2)
    }

    func stepRow(_ number: Int, _ title: String, _ detail: String) -> some View {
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
        .accessibilityElement(children: .combine)
    }

    /// One line under the app's name: what the check-in is.
    static func intro(_ client: AIClient) -> String {
        switch client.scheduleStyle {
        case .askInChat, .pasteIntoTask:
            String(localized: "\(client.name) checks Topset each morning and posts here when something's new.")
        case .askWhenYouLike:
            String(localized: "\(client.name) checks Topset when you ask and posts here when something's new.")
        }
    }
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

    /// When Topset marks it due, so the switch says what it does.
    var detail: String {
        switch self {
        case .beforeTraining: String(localized: "On days you train, before you start")
        case .afterTraining: String(localized: "Once a workout is done")
        case .weekly: String(localized: "Each week, a look back at last week")
        case .monthly: String(localized: "Each month, a look back at last month")
        case .endOfBlock: String(localized: "When a block ends, how it went")
        }
    }
}
