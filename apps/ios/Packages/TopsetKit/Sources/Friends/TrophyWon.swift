import Contracts
import DesignSystem
import Foundation

/// What a finished challenge says over the cup it gave, whoever won it.
struct TrophyWon: Equatable {
    let mark: TrophyCup.Mark
    /// "You won", "Zia won", or for one won together how it ended.
    let title: String
    /// "Tug of war against Maya", "with Maya and Jo", or only what it was when a friend won.
    let who: String?
    /// "by 2.3 mi", where one line says it.
    let detail: String?
    /// In the cup; nobody for a month won, which is always the lifter's.
    var winners: [Race.Side] = []
    /// The lifter won it, so it is one more on their shelf.
    var isMine = true
    /// "Zia has won 2 against you", when a friend won.
    var tally: String?

    /// A month won in a challenge that starts itself.
    init(_ win: AutomaticChallengesRecord.Win) {
        mark = win.kind.trophy.mark
        (title, who, detail) = (AutomaticText.title(win), AutomaticText.detail(win), nil)
    }

    /// Nil for a tie, and for a game nobody won.
    init?(_ result: RaceResult) {
        guard !result.winners.isEmpty, let trophy = TrophyKind(result.kind) else { return nil }
        mark = trophy.mark
        winners = result.winners
        isMine = result.outcome == .won
        guard isMine else {
            (title, who, tally) = (String(localized: "\(RaceText.who(result.winners)) won"), result.name, result.wins)
            detail = result.kind.isGame || result.kind.isFeat && result.more.isEmpty ? nil : result.detail
            return
        }
        let names = RaceText.who(result.others)
        title = result.kind.isTogether ? result.headline : String(localized: "You won")
        who =
            result.kind.isTogether
            ? String(localized: "with \(names)") : String(localized: "\(result.name) against \(names)")
        detail = result.kind.isGame || result.kind.isFeat ? nil : result.detail
    }
}
