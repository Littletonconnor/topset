import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The lifter, then every friend who trains a lift and shows it.
struct LiftPeople: Equatable {
    private(set) var all: [FriendRecord] = []
    private(set) var colors: [String: PlateColor] = [:]

    init() {}

    init(_ tab: FriendsTabRecord, exerciseID: String) {
        all = tab.people.filter(\.me) + tab.friends(training: exerciseID)
        colors = FriendRecord.places(tab.people).mapValues(PlateColor.init(place:))
    }

    var hasFriends: Bool { all.contains { !$0.me } }

    func friend(_ id: String) -> FriendRecord? { all.first { !$0.me && $0.athleteID == id } }
}

/// Keeps a lift's page up to date with friends: who trains the lift, from the
/// phone, and their workouts, asked of the server each time the page opens.
/// It sits on the page itself, because SwiftUI never runs the tasks of a view
/// that draws nothing, and the row of faces draws nothing until this has read.
struct ReadsLiftPeople: ViewModifier {
    let exerciseID: String
    @Binding var people: LiftPeople
    @Binding var friendID: String?
    @Binding var outcome: FriendLiftsRead
    /// Goes up to ask again.
    let attempt: Int

    @Environment(SyncService.self) private var sync: SyncService?
    @Query private var states: [FriendsState]

    private struct Asked: Equatable {
        let exerciseID: String
        let hasFriends: Bool
        let attempt: Int
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: states.first?.version, initial: true) { read() }
            .task(id: Asked(exerciseID: exerciseID, hasFriends: people.hasFriends, attempt: attempt)) {
                guard people.hasFriends else { return }
                outcome = .reading
                let answer = await sync?.refreshFriendLifts(exerciseID) ?? .needsAccount
                guard !Task.isCancelled else { return }
                outcome = answer
            }
    }

    private func read() {
        people = LiftPeople(states.first?.tab ?? .empty, exerciseID: exerciseID)
        // Someone who left, or stopped showing the lift, leaves the page on the lifter's own.
        if let friendID, people.friend(friendID) == nil { self.friendID = nil }
    }
}
