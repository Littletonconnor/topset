import Contracts
import DesignSystem
import Store
import SwiftUI

/// Friends asking whether the lifter ran with them, at the top of the Friends
/// tab: Yes links the lifter's own run, or adds one with the same distance and
/// time; Not me says no, and nobody is told. Nothing shows when none wait.
struct RanWithAsksSection: View {
    let asks: [RanWithAskRecord]
    let sync: SyncService

    @State private var answering: String?
    @State private var refusal: String?

    var body: some View {
        if !asks.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Ran with you")
                VStack(spacing: 0) {
                    ForEach(Array(asks.enumerated()), id: \.element.id) { index, ask in
                        if index > 0 { Divider().padding(.leading, Space.s4) }
                        row(ask, leads: index == 0)
                    }
                }
                .cardSurface()
                if let refusal {
                    Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
    }

    /// The first ask's Yes is the page's one solid blue button; the rest are tinted.
    private func row(_ ask: RanWithAskRecord, leads: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(spacing: Space.s3) {
                FriendFace(id: ask.fromID, name: ask.fromName, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: RanWithText.ask(ask)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: RanWithText.run(ask))
                        .font(.topsetFootnote)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            }
            .accessibilityElement(children: .combine)
            ButtonPair {
                CardButton("Not me", .gray) { answer(ask, yes: false) }
                CardButton(answering == ask.id ? "Saving" : "Yes", leads ? .filled : .tinted) { answer(ask, yes: true) }
            }
            .disabled(answering != nil)
            Text(verbatim: RanWithText.yesDetail(ask)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func answer(_ ask: RanWithAskRecord, yes: Bool) {
        answering = ask.id
        Task {
            refusal = RanWithText.problem(await sync.answerRanWith(ask.id, yes: yes))
            answering = nil
        }
    }
}
