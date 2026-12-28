import Contracts
import DesignSystem
import Store
import SwiftUI

/// "Sam joined", in Friends on Today: the lifter throwing Sam the ball, and the button that challenges Sam.
/// The whole card starts it, and ✕ goes back to the usual card.
struct JoinedCard: View {
    let joined: JoinedFriends
    let sharesDays: Bool
    let colors: [String: PlateColor]
    let onChallenge: () -> Void
    let onHide: () -> Void

    var body: some View {
        SetupCard(
            joined.title, detail: joined.detail(sharesDays: sharesDays), light: TrailLight(at: .now),
            onOpen: onChallenge, onHide: onHide
        ) {
            ZStack(alignment: .bottom) {
                TrainingTogether(friends: joined.friends.map(friend), isOverButton: true)
                StartPill(title: Text(verbatim: joined.button), isStart: false).inFixedShape().padding(.bottom, 14)
            }
        }
    }

    private func friend(_ person: FriendRecord) -> TrainingTogether.Friend {
        .init(id: person.athleteID, name: person.displayName, color: colors[person.athleteID] ?? .red)
    }
}
