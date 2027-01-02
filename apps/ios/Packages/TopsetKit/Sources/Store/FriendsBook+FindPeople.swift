import Contracts
import Foundation

/// Being found by name by everyone on Topset.
extension FriendsBook {
    /// Lists someone who has been told they will be.
    public func letEveryoneFind(at date: Date = .now) {
        guard let state = state(), let known = state.knownSharing, known.listed == .untold else { return }
        var sharing = known
        sharing.listed = .on
        setSharing(sharing, at: date)
    }

    /// Notes that the lifter has seen that everyone can find them by name.
    public func toldAboutFindPeople(at date: Date = .now) {
        guard let state = state(), state.tellsAboutFindPeople, state.listedToldAt == nil else { return }
        state.listedToldAt = date
        commit("friends.listed-told")
    }

    /// Lists the lifter a day after they were told, whether or not they tapped OK.
    ///
    /// - Returns: Whether there is a change to send.
    public func letEveryoneFindOnceTold(at date: Date = .now) -> Bool {
        guard let state = state(), state.tellsAboutFindPeople, let told = state.listedToldAt,
            date.timeIntervalSince(told) >= Self.notice
        else { return false }
        letEveryoneFind(at: date)
        return true
    }
}
