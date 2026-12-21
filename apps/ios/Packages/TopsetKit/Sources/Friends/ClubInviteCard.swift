import Contracts
import DesignSystem
import Store
import SwiftUI

/// An invite waiting on the lifter: who sent it, who's in, and Accept or Not
/// now. At 3 clubs, Accept gives way to the reason; Not now still works.
struct ClubInviteCard: View {
    let club: ClubRecord
    let atLimit: Bool
    let sync: SyncService

    @State private var answering = false
    @State private var refusal: String?

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                NavigationLink(value: ClubRoute(clubID: club.id)) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: club.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            Text(
                                verbatim:
                                    "\(ClubText.invite(club)) · \(ClubText.people(club)) · \(ClubText.month(club))"
                            )
                            .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                        }
                        Spacer(minLength: Space.s2)
                        Chevron()
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                if atLimit {
                    Text("You're in 3 monthly groups. Leave one to accept; the invite waits.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                if let refusal {
                    Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                HStack(spacing: Space.s3) {
                    if !atLimit {
                        Button(answering ? "Accepting" : "Accept") { answer(join: true) }
                            .buttonStyle(.borderedProminent)
                    }
                    Button("Not now") { answer(join: false) }
                        .buttonStyle(.bordered)
                }
                .disabled(answering)
            }
        }
    }

    private func answer(join: Bool) {
        answering = true
        Task {
            let outcome: SyncService.StepAnswer
            if join {
                outcome = await sync.joinClub(club.id)
            } else {
                outcome = await sync.declineClub(club.id)
            }
            answering = false
            refusal = ClubSteps.problem(outcome)
        }
    }
}

/// A monthly group's page, pushed from the list of challenges.
struct ClubRoute: Hashable {
    let clubID: String
}

/// What a club step's answer says to the lifter, or nil when it went through.
enum ClubSteps {
    static func problem(_ answer: SyncService.StepAnswer) -> String? {
        switch answer {
        case .done: nil
        case .refused(let why): why
        case .needsAccount: String(localized: "Sign in to run together.")
        case .offline: String(localized: "Connect to the internet and try again.")
        }
    }
}
