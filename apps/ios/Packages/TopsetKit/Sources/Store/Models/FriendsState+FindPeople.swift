import Contracts
import Foundation

/// Everyone on Topset by name, and whether the lifter has been told they are one of them.
extension FriendsState {
    /// The list as last read, A to Z; nil while Find people is off for this lifter.
    public var people: FindPeopleRecord? {
        peopleData.flatMap { data in RecordReader.read(FindPeopleRecord.self, from: data) }
    }

    func apply(_ people: FindPeopleRecord?) {
        let latest = people.flatMap { value in Diagnostics.attempt { try WireFormat.encoder().encode(value) } }
        guard latest != peopleData else { return }
        peopleData = latest
        lifters = people?.lifters
        version &+= 1
    }

    /// The lifter hasn't been told on any phone that everyone can find them by name, so nobody does yet. One thing is
    /// told at a time, and this comes after the others.
    public var tellsAboutFindPeople: Bool {
        guard lifters != nil, let known = knownSharing else { return false }
        return known.listed == .untold && !tellsAboutWeights && !tellsAboutFriendsOfFriends
    }
}
