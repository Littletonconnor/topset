import Contracts
import Testing

@Suite("Athlete id from an account")
struct TypedIDAccountTests {
    /// The same pairs the API's athleteIdForUser gives.
    @Test(
        "matches the server's id for the same account",
        arguments: [
            ("8d1b2f6a-3c4e-4f5a-9b7c-1d2e3f4a5b6c", "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC"),
            ("00000000-0000-0000-0000-000000000000", "ath_00000000000000000000000000"),
            ("FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF", "ath_7ZZZZZZZZZZZZZZZZZZZZZZZZZ"),
        ]
    )
    func matchesServer(account: String, expected: String) {
        #expect(AthleteID(accountID: account)?.rawValue == expected)
    }

    @Test("anything but a UUID has no id", arguments: ["", "dana@example.com", "8d1b2f6a3c4e4f5a9b7c1d2e3f4a5b6c0"])
    func rejects(account: String) {
        #expect(AthleteID(accountID: account) == nil)
    }
}
