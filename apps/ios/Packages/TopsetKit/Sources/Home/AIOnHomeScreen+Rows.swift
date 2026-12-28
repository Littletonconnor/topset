import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Your AI on Home's rows: the numbered steps and the silenced topics.
extension AIOnHomeScreen {
    var blocksSection: some View {
        Section("Topics you silenced") {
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

    func intro(_ text: String, client: AIClient? = nil) -> some View {
        SceneCard("clean-and-jerk", title: Text("Your AI posts to Today"), detail: Text(verbatim: text)) {
            if let client { AIMark(client: client.rawValue, size: 40) }
        }
        .listRowInsets(EdgeInsets())
        .padding(.bottom, Space.s2)
    }

    func stepRow(_ number: Int, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            StepNumber(number)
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
            String(
                localized: "\(client.name) looks back each week and when a program ends, and posts what it finds here.")
        case .askWhenYouLike:
            String(localized: "\(client.name) looks back when you ask, and posts what it finds here.")
        }
    }
}
