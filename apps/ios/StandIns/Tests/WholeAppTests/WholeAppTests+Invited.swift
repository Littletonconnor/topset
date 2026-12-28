import Contracts
import Foundation
import Store
import SwiftUI
import Testing

@testable import Friends

extension WholeAppTests {
    /// Maya asked Sam and Jo. Jo hasn't answered, so it still waits after Sam's yes.
    @MainActor
    @Suite("Answering a challenge", .serialized)
    struct Invited {
        @Test("I'm in closes the page while others still have to answer")
        func joins() async throws {
            let reading = try await open { .done(try Self.challenge(mine: "joined")) }
            try #require(reading.buttons.last { $0.words.contains("I’m in") }).tap()
            #expect(await reading.shows("You’re in"))
            #expect(await reading.closes("Keep the sun up"))
            await reading.close()
        }

        @Test("a yes the server turns down says why and can be tried again")
        func refused() async throws {
            let reading = try await open { .refused("This invite ran out.") }
            try #require(reading.buttons.last { $0.words.contains("I’m in") }).tap()
            #expect(await reading.shows("This invite ran out."))
            #expect(reading.buttons.contains { $0.words.contains("I’m in") && $0.isEnabled })
            await reading.close()
        }

        @Test("Not now closes it too")
        func declines() async throws {
            let reading = try await open { .offline }
            try #require(reading.buttons.last { $0.words.contains("Not now") }).tap()
            #expect(await reading.closes("Keep the sun up"))
            await reading.close()
        }

        private func open(
            _ join: @escaping @MainActor () throws -> SyncService.ChallengeAnswer
        ) async throws -> ScreenReading {
            let week = FriendsWeek(tab: .empty, own: OwnWeek(), monday: "2026-12-28", sharesDays: true)
            let race = try #require(Race(try Self.challenge(mine: "invited"), week: week))
            #expect(race.stage == .asked)
            let reading = ScreenReading(Page(race: race, join: join))
            #expect(await reading.shows("Keep the sun up"))
            return reading
        }

        /// As the server sends it: "invited" until everyone has answered, whoever has said yes.
        private static func challenge(mine: String) throws -> ChallengeRecord {
            let members = [("maya", "Maya", "joined"), ("sam", "Sam", mine), ("jo", "Jo", "invited")]
                .map { id, name, state in
                    #"{"athlete_id":"\#(id)","display_name":"\#(name)","me":\#(id == "sam"),"state":"\#(state)"}"#
                }
            let json = """
                {"id":"chl_sun","kind":"sun","starts_on":"2026-12-28","ends_on":"2027-01-03",
                "answer_by":"2026-12-31","state":"invited","invited_by":"maya","can_pause":false,"several":true,
                "members":[\(members.joined(separator: ","))]}
                """
            return try JSONDecoder().decode(ChallengeRecord.self, from: Data(json.utf8))
        }
    }

    /// Today with the invite open on it.
    private struct Page: View {
        let race: Race
        let join: @MainActor () throws -> SyncService.ChallengeAnswer
        @State private var answering: Race?

        var body: some View {
            Text("Today")
                .onAppear { answering = race }
                .sheet(item: $answering) { race in
                    RaceInviteSheet(race: race, join: { (try? join()) ?? .offline }, onDecline: {})
                }
        }
    }
}

extension ScreenReading {
    /// Whether the screen comes to say `text` within three seconds.
    @MainActor
    fileprivate func shows(_ text: String) async -> Bool {
        await comes { self.words.contains { $0.contains(text) } }
    }

    /// Whether `text` goes from the screen within three seconds.
    @MainActor
    fileprivate func closes(_ text: String) async -> Bool {
        await comes { !self.words.contains { $0.contains(text) } }
    }

    @MainActor
    private func comes(_ isSo: () -> Bool) async -> Bool {
        for _ in 0..<150 {
            await settle(limit: 20)
            if isSo() { return true }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return false
    }
}
