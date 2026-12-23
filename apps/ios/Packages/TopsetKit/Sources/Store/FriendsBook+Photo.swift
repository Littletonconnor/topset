import Foundation

/// Whether friends see the lifter's profile photo. A photo is sent only while
/// they do; turning it off deletes the server's copy.
extension FriendsBook {
    /// Friends see the photo, or will once one is picked. A photo picked before
    /// there was a choice stays on this iPhone until the lifter shows it.
    public static func showsPhoto(_ state: FriendsState?, hasPhoto: Bool) -> Bool {
        switch state?.photoChoice ?? .undecided {
        case .undecided: !hasPhoto
        case .shown: true
        case .hidden: false
        }
    }

    /// The Show to friends switch.
    public func setShowsPhoto(_ on: Bool, hasPhoto: Bool, at date: Date = .now) {
        let state = state() ?? insertState(at: date)
        state.photoChoice = on ? .shown : .hidden
        if !on {
            Outbox.enqueue(.deletePhoto, recordID: "me", in: context, at: date)
        } else if hasPhoto {
            Outbox.enqueue(.putPhoto, recordID: "me", in: context, at: date)
        }
        commit("friends.photo")
    }

    /// The lifter picked, changed or removed their photo: friends' copies follow while they see it.
    public func photoChanged(hadPhoto: Bool, hasPhoto: Bool, at date: Date = .now) {
        guard Self.showsPhoto(state(), hasPhoto: hadPhoto) else { return }
        let state = state() ?? insertState(at: date)
        state.photoChoice = .shown
        Outbox.enqueue(hasPhoto ? .putPhoto : .deletePhoto, recordID: "me", in: context, at: date)
        commit("friends.photo")
    }
}
