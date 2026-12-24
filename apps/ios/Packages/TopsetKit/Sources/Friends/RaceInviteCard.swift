import Contracts
import DesignSystem
import Store
import SwiftUI

/// A friend's invite: where the two of you stand, what wins it, and one
/// answer. A sheet from its row on Today and on Friends.
struct RaceInviteCard: View {
    let race: Race
    let sync: SyncService
    /// Says no; the friend is not told.
    let onDecline: () -> Void

    @State private var joining = false
    @State private var refusal: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RacePicture(kind: race.kind, sides: race.sides, exerciseID: race.exerciseID)
                .frame(height: 150)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("\(race.friend.firstName) challenged you").font(.topsetTitle3).foregroundStyle(Palette.ink)
                    Text(verbatim: refusal ?? RaceText.invite(race, today: LocalDate.string(for: .now)))
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
                .accessibilityElement(children: .combine)
                ButtonPair {
                    CardButton(joining ? "Joining" : "I’m in", action: join).disabled(joining)
                    CardButton("Not now", .gray, action: onDecline)
                }
            }
            .padding(Space.s4)
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private func join() {
        joining = true
        Task {
            refusal = RaceText.refusal(await sync.acceptChallenge(race.id))
            joining = false
        }
    }
}
