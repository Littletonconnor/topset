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
@Suite("A friend's lift, opened from Friends")
struct FriendLiftScreenTests {
    private static let squat = "back-squat"

    private static func person(_ id: String, me: Bool = false, lifts: [String] = []) -> FriendRecord {
        FriendRecord(athleteID: id, displayName: id, me: me, friendsSince: nil, week: nil, lifts: lifts)
    }

    private let tab = FriendsTabRecord(
        people: [
            person("sam", me: true), person("justin", lifts: [squat]), person("ben"),
        ], latest: [], strength: [])

    @Test("only a friend who shows the lift has a page of it")
    func shown() {
        #expect(FriendLiftScreen.friend("justin", showing: Self.squat, in: tab) != nil)
        #expect(FriendLiftScreen.friend("justin", showing: "barbell-row", in: tab) == nil)
        #expect(FriendLiftScreen.friend("ben", showing: Self.squat, in: tab) == nil)
        #expect(FriendLiftScreen.friend("sam", showing: Self.squat, in: tab) == nil)
    }

    @Test("the title says whose lift it is, and only the lift until they are read")
    func title() {
        #expect(FriendLiftScreen.title("Justin", lift: "Back Squat") == "Justin’s Back Squat")
        #expect(FriendLiftScreen.title(nil, lift: "Back Squat") == "Back Squat")
    }

    #if canImport(UIKit)
        @Test("opening the page asks the server for their workouts")
        func asks() async throws {
            let container = try TopsetStore.makeContainer(inMemory: true)
            DemoSeed.apply("friends", to: container.mainContext)
            let riley = try #require(
                try container.mainContext.fetch(FetchDescriptor<FriendsState>()).first?.tab
                    .friends(training: Self.squat).first)
            let asked = Asked()
            let host = UIHostingController(
                rootView: FriendLiftScreen(exerciseID: Self.squat, friendID: riley.athleteID) {
                    asked.outcomes.append($0)
                }
                .modelContainer(container)
                .environment(SyncService(container: container)))
            // Package tests run with no app scene, and the window stays shown: see `HomeScreenTests`.
            let window = try #require((UIWindow.self as NSObject.Type).init() as? UIWindow)
            window.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
            window.rootViewController = host
            window.isHidden = false
            Self.shown.append(window)
            defer { window.rootViewController = nil }
            let deadline = ContinuousClock.now + .seconds(15)
            while asked.outcomes.isEmpty, ContinuousClock.now < deadline {
                Self.turnRunLoop()
                try await Task.sleep(for: .milliseconds(20))
            }
            // The answer of a phone with no account, which only comes from having asked.
            #expect(asked.outcomes.first == .needsAccount)
        }

        @MainActor private static var shown: [UIWindow] = []

        @MainActor
        final class Asked {
            var outcomes: [FriendLiftsRead] = []
        }

        private static func turnRunLoop() {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
        }
    #endif
}
