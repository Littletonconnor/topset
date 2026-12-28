import APIClient
import Contracts
import Foundation
import SwiftData
import os

/// Profile photos: the lifter's goes up while friends see it, and friends'
/// come down, each only when its version changed.
extension SyncEngine {
    func sendPhoto(_ kind: OutboxEntry.Kind, using api: TopsetAPI) async throws {
        guard kind == .putPhoto else { return try await api.deletePhoto() }
        let (jpeg, locked) = await MainActor.run {
            ProfilePhoto.shared.readIfLocked()
            return (ProfilePhoto.shared.jpeg, ProfilePhoto.shared.isLocked)
        }
        // The file can't be read while the phone is locked: try again later.
        if locked { throw APIError.unavailable(status: nil) }
        guard let jpeg else { return }
        try await api.putPhoto(jpeg)
    }

    /// Best effort: a failed read keeps the photos the phone has and never
    /// stops the rest of Friends from refreshing.
    func pullPhotos(into state: FriendsState, using api: TopsetAPI) async {
        do {
            let latest = try await api.friendPhotos()
            try await pullFriendPhotos(latest.friends, using: api)
            try await pullOwnPhoto(latest.mine, into: state, using: api)
        } catch  where Outbox.isCancellation(error) {
            // Stopped, not failed: the next pass reads them.
        } catch {
            Self.log.error("Friends' photos read failed: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "friends.photos")
        }
    }

    private func pullFriendPhotos(_ latest: [FriendPhotosRecord.Version], using api: TopsetAPI) async throws {
        let versions = Dictionary(latest.map { ($0.athleteID, $0.version) }, uniquingKeysWith: { first, _ in first })
        var kept: [String: FriendPhotoState] = [:]
        let listed = shownInLists()
        for photo in try modelContext.fetch(FetchDescriptor<FriendPhotoState>()) {
            if versions[photo.id] != nil {
                kept[photo.id] = photo
            } else if !listed.contains(photo.id) {
                modelContext.delete(photo)
            }
        }
        for (id, version) in versions where kept[id]?.version != version {
            guard let photo = try await photo(of: id, using: api) else { continue }
            keep(photo, of: id)
        }
    }

    func keep(_ photo: FriendPhotoRecord, of id: String) {
        var descriptor = FetchDescriptor<FriendPhotoState>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        if let stored = Diagnostics.attempt({ try modelContext.fetch(descriptor) })?.first {
            stored.version = photo.version
            stored.jpeg = photo.jpeg
        } else {
            modelContext.insert(FriendPhotoState(id: id, version: photo.version, jpeg: photo.jpeg))
        }
    }

    /// Nil when they stopped showing it since the list was read.
    func photo(of id: String, using api: TopsetAPI) async throws -> FriendPhotoRecord? {
        do {
            return try await api.friendPhoto(of: id)
        } catch APIError.rejected(status: 404, _) {
            return nil
        }
    }

    /// What the server's copy of the lifter's own photo means for this phone.
    enum OwnPhoto: Equatable {
        case upToDate
        /// Another phone took it back: this one stops showing its photo.
        case takenBack
        /// Picked on another phone, or this is a new one: the photo comes down.
        case newer
    }

    static func ownPhoto(server: String?, phone: String?, choice: FriendsState.PhotoChoice) -> OwnPhoto {
        guard let server else { return choice == .shown && phone != nil ? .takenBack : .upToDate }
        return server == phone && choice == .shown ? .upToDate : .newer
    }

    /// A choice still waiting to go up wins over what the server has.
    private func pullOwnPhoto(_ server: FriendPhotosRecord.Version?, into state: FriendsState, using api: TopsetAPI)
        async throws
    {
        let (phone, locked) = await MainActor.run {
            ProfilePhoto.shared.readIfLocked()
            return (ProfilePhoto.shared.version, ProfilePhoto.shared.isLocked)
        }
        guard !locked, !photoWaiting else { return }
        switch Self.ownPhoto(server: server?.version, phone: phone, choice: state.photoChoice) {
        case .upToDate: return
        case .takenBack: state.photoChoice = .hidden
        case .newer:
            if let server, server.version != phone {
                guard let photo = try await photo(of: server.athleteID, using: api), !photoWaiting else { return }
                await ProfilePhoto.shared.adopt(photo.jpeg)
            }
            state.photoChoice = .shown
        }
    }

    private var photoWaiting: Bool { waiting(.putPhoto) || waiting(.deletePhoto) }
}
