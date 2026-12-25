import Store
import SwiftData
import SwiftUI
import Testing

@testable import Contracts
@testable import History

#if canImport(UIKit)
    import UIKit
#endif

@MainActor
@Suite("Friends on a lift's page")
struct LiftPeopleTests {
    private static let squat = "back-squat"

    private static func person(_ id: String, me: Bool = false, lifts: [String] = []) -> FriendRecord {
        FriendRecord(athleteID: id, displayName: id, me: me, friendsSince: nil, week: nil, lifts: lifts)
    }

    private let tab = FriendsTabRecord(
        people: [
            person("sam", me: true), person("justin", lifts: [squat]), person("ben"),
        ], latest: [], strength: [])

    @Test("the lifter, then only the friends who show the lift")
    func people() {
        let people = LiftPeople(tab, exerciseID: Self.squat)
        #expect(people.all.map(\.athleteID) == ["sam", "justin"])
        #expect(people.hasFriends)
        #expect(people.friend("justin") != nil)
        #expect(people.friend("sam") == nil)
        #expect(people.friend("ben") == nil)
        #expect(!LiftPeople(tab, exerciseID: "barbell-row").hasFriends)
    }

    #if canImport(UIKit)
        /// What the page holds, kept where the test can read it.
        @Observable
        final class Page {
            var people = LiftPeople()
            var friendID: String? = "riley"
            var outcome = FriendLiftsRead.reading
        }

        /// A page as `ExerciseScreen` builds it: the row of faces has nothing to draw at first.
        struct Host: View {
            @Bindable var page: Page

            var body: some View {
                ScrollView {
                    VStack { LiftPeopleRow(people: page.people, friendID: $page.friendID) }
                }
                .modifier(
                    ReadsLiftPeople(
                        exerciseID: LiftPeopleTests.squat, people: $page.people, friendID: $page.friendID,
                        outcome: $page.outcome, attempt: 0))
            }
        }

        @Test("opening the page reads its friends and asks for their workouts")
        func asks() async throws {
            let container = try TopsetStore.makeContainer(inMemory: true)
            DemoSeed.apply("friends", to: container.mainContext)
            let riley = try #require(
                try container.mainContext.fetch(FetchDescriptor<FriendsState>()).first?.tab
                    .friends(training: Self.squat).first)
            let page = Page()
            page.friendID = riley.athleteID
            let host = UIHostingController(
                rootView: Host(page: page).modelContainer(container)
                    .environment(SyncService(container: container)))
            // Package tests run with no app scene: see `HomeScreenTests`.
            let window = try #require((UIWindow.self as NSObject.Type).init() as? UIWindow)
            window.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
            window.rootViewController = host
            window.makeKeyAndVisible()
            let deadline = ContinuousClock.now + .seconds(15)
            while page.outcome == .reading, ContinuousClock.now < deadline {
                Self.turnRunLoop()
                try await Task.sleep(for: .milliseconds(20))
            }
            #expect(page.people.hasFriends)
            #expect(page.friendID == riley.athleteID)
            // The answer of a phone with no account, which only comes from having asked.
            #expect(page.outcome == .needsAccount)
            window.isHidden = true
        }

        private static func turnRunLoop() {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
        }
    #endif
}
