import Contracts
import DesignSystem
import SwiftUI

/// A cup for a challenge won, or the plate for a trophy given along the way.
struct TrophyPicture: View {
    let kind: TrophyKind
    let width: CGFloat

    var body: some View {
        if kind.isCup {
            TrophyCup(kind.mark).frame(width: width, height: width * TrophyCup.tall)
        } else {
            TrophyPlate(ChallengeText.trophySymbol(kind), color: ChallengeText.trophyColor(kind), size: width)
        }
    }
}
