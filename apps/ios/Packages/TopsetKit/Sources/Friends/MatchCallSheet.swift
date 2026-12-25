import Contracts
import DesignSystem
import SwiftUI

/// The lifter's call in Match me: pick a bodyweight move, say how much they
/// just did, and see what that comes to for everyone else.
struct MatchCallSheet: View {
    let race: Race
    let play: MakePlay

    @Environment(\.dismiss) private var dismiss
    @State private var move = MatchMove.pushUp
    @State private var amount = 0
    @State private var sending = false
    @State private var refusal: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    moves
                    count
                    Text(verbatim: refusal ?? String(localized: "Do it first, then send it."))
                        .font(.topsetFootnote)
                        .foregroundStyle(refusal == nil ? Palette.ink2 : Palette.attention)
                        .padding(.horizontal, Space.s1)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle("Your call")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
            }
            .safeAreaBar(edge: .bottom) {
                PrimaryButton(String(localized: "I did \(GameText.set(amount, of: move))"), detail: nil, action: send)
                    .working(sending)
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
        .onAppear { amount = usual(move) }
        .cue(.selection, trigger: move)
    }

    private var moves: some View {
        VStack(spacing: 0) {
            ForEach(MatchMove.allCases, id: \.self) { option in
                if option != MatchMove.allCases.first { Divider().padding(.leading, 72) }
                Button {
                    move = option
                    amount = usual(option)
                } label: {
                    row(option)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(option == move ? .isSelected : [])
            }
        }
        .cardSurface()
    }

    private func row(_ option: MatchMove) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(option.rawValue, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: GameText.name(option)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text("Your best is \(GameText.amount(best(option, of: race.me), of: option))")
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
            if option == move {
                Image(systemName: "checkmark")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.accentText)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 64)
        .contentShape(.rect)
    }

    private var count: some View {
        let step = move.isHeld ? 5 : 1
        return Stepper(value: $amount, in: step...Self.most(move), step: step) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: GameText.amount(amount, of: move))
                    .numberStyle(.md)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: shares).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            }
        }
        .padding(Space.s4)
        .cardSurface()
    }

    /// "13 for Maya, 16 for Jo".
    private var shares: String {
        let mine = best(move, of: race.me)
        return race.others.filter { $0.play.letters < RacePlay.mostLetters }.prefix(3).map { side in
            let target = move.target(amount: amount, best: mine, theirs: best(move, of: side))
            return String(localized: "\(GameText.amount(target, of: move)) for \(side.firstName)")
        }
        .joined(separator: ", ")
    }

    private func best(_ move: MatchMove, of side: Race.Side) -> Int { side.play.bests[move] ?? move.usual }

    /// It opens at four fifths of the lifter's best.
    private func usual(_ move: MatchMove) -> Int {
        let mine = best(move, of: race.me)
        return min(move.target(amount: 4, best: 5, theirs: mine), Self.most(move))
    }

    /// As the server takes it: an hour of holding, or as many reps.
    private static func most(_ move: MatchMove) -> Int { move.isHeld ? 3600 : 999 }

    private func send() {
        guard let round = race.game.match?.round else { return }
        sending = true
        Task {
            refusal = await play(.call(round: round, move: move, amount: amount))
            sending = false
            if refusal == nil { dismiss() }
        }
    }
}
