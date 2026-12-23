import Contracts
import DesignSystem
import Store
import SwiftUI

/// Friends asking whether the lifter ran with them, at the top of Friends, the
/// two of you on the trail: Yes links the lifter's own run, or adds one with the same distance and
/// time; Not me says no, and nobody is told. Nothing shows when none wait.
struct RanWithAsksSection: View {
    let asks: [RanWithAskRecord]
    let colors: [String: PlateColor]
    let sync: SyncService

    @State private var answering: String?
    @State private var refusal: String?

    var body: some View {
        if !asks.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Ran with you")
                ForEach(asks) { row($0, leads: $0.id == asks.first?.id) }
                if let refusal {
                    Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
    }

    /// The first ask's Yes is the page's one solid blue button; the rest are tinted.
    private func row(_ ask: RanWithAskRecord, leads: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ComingAlong(
                friend: .init(id: ask.fromID, name: ask.fromName, color: colors[ask.fromID] ?? .red), faceSize: 40
            )
            .frame(height: 120)
            answers(ask, leads: leads).padding(Space.s4)
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private func answers(_ ask: RanWithAskRecord, leads: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(spacing: Space.s3) {
                FriendFace(id: ask.fromID, name: ask.fromName, color: colors[ask.fromID])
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
