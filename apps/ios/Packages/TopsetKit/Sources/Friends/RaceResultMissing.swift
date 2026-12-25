import Contracts
import DesignSystem
import SwiftUI

/// The land with no race on it: a notification can open before the sync that
/// brings its result, and an older kind of challenge has only its words.
struct RaceResultMissing: View {
    let older: ChallengeResultRecord?

    var body: some View {
        RaceScene(kind: .distance, sides: [], light: .dusk) {
            RaceWords(
                title: older.map { ChallengeText.outcome($0) } ?? String(localized: "Result on its way"),
                detail: older.map(ChallengeText.what) ?? String(localized: "It shows here once Topset syncs."))
        }
    }
}
