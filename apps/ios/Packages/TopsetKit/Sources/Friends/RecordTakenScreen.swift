import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A record the lifter took from a friend, to open.
struct RecordTaken: Identifiable, Equatable {
    let board: RecordBoard
    var id: String { board.id }
    /// Its card's: the same record taken again, by more, is news again.
    var cardID: String { "record-\(id)-\(board.holder.entry.value)" }

    /// The newest one not yet seen, nor its card hidden; nil when there is none.
    static func unseen(_ state: FriendsState, but hidden: WaitingHidden) -> RecordTaken? {
        guard !state.takenRecords.isEmpty, let leaders = Leaders(state) else { return nil }
        return state.takenRecords.reversed().lazy.compactMap { leaders.record($0) }
            .filter(\.isMine).map { RecordTaken(board: $0) }
            .first { !hidden.has($0.cardID, for: nil) }
    }
}

/// A record that is now the lifter's, over everything: the lift, by how much, and whom they passed.
struct RecordTakenScreen: View {
    let taken: RecordTaken

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let light = TrailLight(at: .now)
        let board = taken.board
        ScrollView {
            VStack(spacing: Space.s3) {
                LeaderFace(person: board.holder.person, size: 84)
                    .padding(Space.s1)
                    .overlay { Circle().strokeBorder(Palette.recordShape, lineWidth: 4) }
                VStack(spacing: Space.s1) {
                    Text(verbatim: RecordText.taken(board)).font(.topsetLargeTitle)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: RecordText.takenBy(board)).font(.topsetTitle3)
                }
                .onSky(light)
                .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s8)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background {
            LiftScene(board.picture, light: light, across: 0.5, share: 0.46, clear: 110).clearStatusBar(on: light)
                .ignoresSafeArea()
        }
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Done") {
                FriendsBook(context: context).sawRecord(taken.id)
                dismiss()
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .cueOnAppear(.newBest)
    }
}
