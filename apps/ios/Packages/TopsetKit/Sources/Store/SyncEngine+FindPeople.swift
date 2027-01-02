import APIClient
import Contracts
import Foundation
import os

/// How many lifters there are and everyone by name. Long, and it changes slowly, so it is read every hour and as its
/// page opens.
extension SyncEngine {
    static let peopleInterval: TimeInterval = 3600

    /// Reads it when it is due, best effort. Switched off for this lifter, it goes.
    func pullPeople(into state: FriendsState, using api: TopsetAPI, now: Date) async {
        guard await FeatureSwitches.shared.isOn(.findPeople) else {
            pulledPeopleAt = nil
            state.apply(nil as FindPeopleRecord?)
            return
        }
        if let pulledPeopleAt, now.timeIntervalSince(pulledPeopleAt) < Self.peopleInterval { return }
        do {
            state.apply(withChangesWaiting(try await api.findPeople()))
            pulledPeopleAt = now
        } catch {
            Self.log.error("Find people read failed: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "friends.people")
        }
    }

    /// Reads it as its page opens.
    func pullPeople(using api: TopsetAPI, now: Date) async throws {
        let people = try await api.findPeople()
        friendsState().apply(withChangesWaiting(people))
        pulledPeopleAt = now
        save()
    }

    /// The server's list with what this phone still has to send: people asked are asked, and people hidden or reported
    /// are gone.
    func withChangesWaiting(_ people: FindPeopleRecord) -> FindPeopleRecord {
        people.asking(waitingIDs(.askFriend)).without(waitingToBlock())
    }
}
