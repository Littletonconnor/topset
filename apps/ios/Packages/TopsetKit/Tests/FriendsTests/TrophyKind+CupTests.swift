import Contracts
import Testing

@testable import Friends

@Suite("Which trophies are cups")
struct TrophyKindCupTests {
    @Test("each challenge won is a cup; a plan kept, a rematch and one week of a race are not")
    func cups() {
        #expect(
            TrophyKind.allCases.filter { !$0.isCup }
                == TrophyKind.allCases.filter {
                    [.planKept, .rematchWon, .leagueWeek].contains($0)
                })
    }

    @Test("every challenge that can be started has a cup that plays it again")
    func again() {
        #expect(Set(TrophyKind.allCases.compactMap(\.race)) == Set(Race.Kind.allCases))
        for kind in TrophyKind.allCases { #expect(!kind.shortName.isEmpty) }
    }
}
