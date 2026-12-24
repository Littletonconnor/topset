import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend asking whether the lifter ran with them: whose run it was, and Yes
/// or Not me. Yes links the lifter's own run, or adds one with the same
/// distance and time; Not me says no, and nobody is told.
struct RanWithAskCard: View {
    let ask: RanWithAskRecord
    let color: PlateColor?
    /// Yes is solid blue; the rest of a list's are tinted.
    let leads: Bool
    let sync: SyncService

    @State private var answering = false
    @State private var refusal: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(spacing: Space.s3) {
                FriendFace(id: ask.fromID, name: ask.fromName, color: color)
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
                CardButton("Not me", .gray) { answer(yes: false) }
                CardButton(answering ? "Saving" : "Yes", leads ? .filled : .tinted) { answer(yes: true) }
            }
            .disabled(answering)
            Text(verbatim: refusal ?? RanWithText.yesDetail(ask)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .cardSurface()
    }

    private func answer(yes: Bool) {
        answering = true
        Task {
            refusal = RanWithText.problem(await sync.answerRanWith(ask.id, yes: yes))
            answering = false
        }
    }
}

/// The question on its own, from its row on Today. Either answer closes it.
struct RanWithAskSheet: View {
    let ask: RanWithAskRecord
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var states: [FriendsState]

    /// Still waiting for an answer.
    private var isAsked: Bool { states.first?.runsTogether.asks.contains { $0.id == ask.id } ?? false }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.s4) {
                    if !typeSize.isAccessibilitySize {
                        ComingAlong(friend: ComingAlong.Friend(id: ask.fromID, name: ask.fromName), faceSize: 40)
                            .frame(height: 130)
                            .clipShape(.rect(cornerRadius: Radius.xl))
                    }
                    RanWithAskCard(ask: ask, color: nil, leads: true, sync: sync)
                }
                .padding(.horizontal, Space.s4)
            }
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium])
        .onChange(of: isAsked) { _, asked in
            if !asked { dismiss() }
        }
    }
}
