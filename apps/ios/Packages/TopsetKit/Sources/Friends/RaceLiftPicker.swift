import Contracts
import DesignSystem
import Store
import SwiftUI

/// Which lift a challenge is on, from the ones everyone in it trains, and on
/// which days. Strength shows over weeks, so it opens on four.
struct RaceLiftPicker: View {
    /// Each friend's first name.
    let friends: [String]
    let lifts: [SharedLiftRecord]
    let sending: Bool
    let refusal: String?
    /// The lift's id, and its first and last day.
    let onSend: (String, ChallengeDates) -> Void

    @State private var picked: String?
    @State private var dates = ChallengeDates.lift()

    private var several: Bool { friends.count > 1 }

    /// The first lift until another is tapped.
    private var lift: String? { picked ?? lifts.first?.exerciseID }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                if lifts.isEmpty {
                    Text(
                        several
                            ? "A lift shows here once you have all trained it three times in 8 weeks, with a set at RPE 8 or harder."
                            : "A lift shows here once you have both trained it three times in 8 weeks, with a set at RPE 8 or harder."
                    )
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink2)
                } else {
                    SectionLabel(several ? "Lifts you all train" : "Lifts you both train")
                    VStack(spacing: 0) {
                        ForEach(lifts, id: \.exerciseID) { shared in
                            if shared.exerciseID != lifts.first?.exerciseID { Divider().padding(.leading, 72) }
                            row(shared)
                        }
                    }
                    .cardSurface()
                    ChallengeDatesCard(dates: $dates)
                    RaceNote(
                        several
                            ? "You all start at zero. The biggest gain in est. max wins, in percent, so nobody’s weights are shown."
                            : "You both start at zero. The biggest gain in est. max wins, in percent, so nobody’s weights are shown."
                    )
                    if let refusal {
                        Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.attention)
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("One lift with \(RaceText.who(friends))")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(friends.isEmpty ? "" : RaceText.challenge(friends), detail: nil) {
                if let lift { onSend(lift, dates) }
            }
            .working(sending)
            .disabled(lift == nil)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .cue(.selection, trigger: picked)
    }

    private func row(_ shared: SharedLiftRecord) -> some View {
        Button {
            picked = shared.exerciseID
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(shared.exerciseID, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: Catalog.name(shared.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    // How the lifter and one friend compare; several have no one line for it.
                    if let friend = friends.first, !several {
                        Text(verbatim: SharedLiftText.line(shared, friend: friend))
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                    }
                }
                .maxLines(2)
                .multilineTextAlignment(.leading)
                Spacer(minLength: Space.s2)
                Image(systemName: "checkmark")
                    .font(.topsetHeadline)
                    .foregroundStyle(.tint)
                    .opacity(shared.exerciseID == lift ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s2)
            .frame(minHeight: 72)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(shared.exerciseID == lift ? [.isButton, .isSelected] : .isButton)
    }
}
