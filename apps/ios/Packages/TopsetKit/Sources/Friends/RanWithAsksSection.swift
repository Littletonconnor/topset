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
                        row(ask)
                    }
                }
                .cardSurface()
                if let refusal {
                    Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
    }

    private func row(_ ask: RanWithAskRecord) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(spacing: Space.s3) {
                FriendFace(name: ask.fromName, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: RanWithText.ask(ask)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: RanWithText.run(ask))
                        .font(.topsetFootnote)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            }
            .accessibilityElement(children: .combine)
            HStack(spacing: Space.s3) {
                Button(answering == ask.id ? "Saving" : "Yes") { answer(ask, yes: true) }
                    .buttonStyle(.borderedProminent)
                Button("Not me") { answer(ask, yes: false) }
                    .buttonStyle(.bordered)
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
            refusal = ClubSteps.problem(await sync.answerRanWith(ask.id, yes: yes))
            answering = nil
        }
    }
}
