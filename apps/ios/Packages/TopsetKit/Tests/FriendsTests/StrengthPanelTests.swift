import Contracts
import Testing

@testable import Friends

@MainActor
@Suite("Who the Strength panel lists")
struct StrengthPanelTests {
    private func rows(friends: Int, gain: Double? = nil) -> [StrengthRowRecord] {
        (0...friends).map { place in
            StrengthRowRecord(
                athleteID: "\(place)", displayName: "Person \(place)", me: place == 0, level: nil, gainPct: gain)
        }
    }

    @Test("two friends fit; with more, one friend and See all")
    func shortened() {
        #expect(StrengthPanel.shortened(rows(friends: 2)).map(\.athleteID) == ["0", "1", "2"])
        #expect(StrengthPanel.shortened(rows(friends: 10)).map(\.athleteID) == ["0", "1"])
    }

    @Test("the title is about gains only when someone has one")
    func title() {
        #expect(!StrengthPanel.isAboutGains(rows(friends: 2)))
        #expect(StrengthPanel.isAboutGains(rows(friends: 2, gain: 3)))
    }
}
