import Contracts
import DesignSystem
import SwiftUI

/// The land with no race on it: a notification can open before the sync that
/// brings its result, and one with nobody else left in it has only its words.
struct RaceResultMissing: View {
    let result: ChallengeResultRecord?

    var body: some View {
        RaceScene(kind: .distance, sides: [], light: .dusk) {
            RaceWords(
                title: result.map { ChallengeText.outcome($0) } ?? String(localized: "Result on its way"),
                detail: result.map(ChallengeText.what) ?? String(localized: "It shows here once Topset syncs."))
        }
    }
}
