import Contracts
import Store
import Training

/// The lifts Raise the bar can be on: every one done for weight and reps, with
/// those everyone in it trains first and then the lifter's own.
struct RaceLifts: Equatable {
    /// One everyone in it trains, and how the lifter and a single friend compare on it.
    struct Shared: Identifiable, Equatable {
        let id: String
        var line: String?
    }

    var shared: [Shared] = []
    /// The lifter's other lifts, the last trained first.
    var yours: [String] = []

    /// Every lift a challenge can be on. The lifter's own exercises aren't in a friend's catalog.
    static let all = Catalog.lifts.filter { $0.tracking == .weightReps }
    private static let ids = Set(all.map(\.id))

    init() {}

    /// - Parameters:
    ///   - trained: the lifter's exercises, the last trained first.
    ///   - friends: each friend in it by first name, with their page once it has been read.
    init(trained: [String], friends: [(name: String, page: FriendPageRecord?)]) {
        let own = trained.filter(Self.ids.contains)
        let theirs = friends.map { friend in
            Set((friend.page?.lifts ?? []).map(\.exerciseID) + (friend.page?.trained ?? []).map(\.exerciseID))
        }
        let isShared = { (id: String) in !theirs.isEmpty && theirs.allSatisfy { $0.contains(id) } }
        // Several friends have no one line for how they compare.
        let only = friends.count == 1 ? friends.first : nil
        shared = own.filter(isShared).map { id in
            let lift = only?.page?.lifts.first { $0.exerciseID == id }
            return Shared(id: id, line: lift.map { SharedLiftText.line($0, friend: only?.name ?? "") })
        }
        yours = own.filter { !isShared($0) }
    }

    /// Every lift not already in the first two, so each is listed once.
    var others: [CatalogExercise] {
        let listed = Set(shared.map(\.id) + yours)
        return Self.all.filter { !listed.contains($0.id) }
    }

    /// What a new one opens on: the lift it was asked for, else one they share, else the lifter's own.
    func first(wanted: String?) -> String {
        wanted.flatMap { Self.ids.contains($0) ? $0 : nil } ?? shared.first?.id ?? yours.first ?? RaceAim.lifts[0]
    }
}
