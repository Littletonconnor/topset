import Contracts
import Foundation

/// Which of the lifter's files, the profile photo and routes, the account has, and which this
/// phone does. A file missing here is never taken for a deleted one: a phone
/// set up from a backup has the list and not the files. Only a delete the
/// lifter made, noted as it happens, takes a file from the account.
struct KeptFileList {
    static let filesKey = "kept.files"
    static let heldKey = "kept.held"
    static let deletedKey = "kept.deleted"

    let defaults: UserDefaults

    init(_ defaults: UserDefaults = .standard) { self.defaults = defaults }

    /// The version of each file the account has, by key.
    private(set) var onAccount: [String: String] {
        get { defaults.dictionary(forKey: Self.filesKey) as? [String: String] ?? [:] }
        nonmutating set { defaults.set(newValue, forKey: Self.filesKey) }
    }

    /// The version of each file this phone's copy stands for.
    private(set) var held: [String: String] {
        get { defaults.dictionary(forKey: Self.heldKey) as? [String: String] ?? [:] }
        nonmutating set { defaults.set(newValue, forKey: Self.heldKey) }
    }

    /// Deleted here, and still to be deleted from the account.
    private(set) var deleted: [String] {
        get { defaults.stringArray(forKey: Self.deletedKey) ?? [] }
        nonmutating set { defaults.set(newValue, forKey: Self.deletedKey) }
    }

    /// What is left to do, given the files here.
    struct Work: Equatable, Sendable {
        var delete: [String]
        var send: [String]
        var fetch: [String]
        /// What signing out now would lose.
        var unsent: Int { delete.count + send.count }
    }

    /// - Parameter here: each file on this phone, with its version when it can change under one key.
    func work(here: [String: String?]) -> Work {
        let (onAccount, held, deleted) = (onAccount, held, deleted)
        let send = here.filter { key, version in
            guard !deleted.contains(key) else { return false }
            guard let version = version else { return onAccount[key] == nil }
            // Changed here since the two last agreed, or never sent.
            return version != onAccount[key] && (held[key] == nil ? onAccount[key] == nil : version != held[key])
        }
        let fetch = onAccount.filter { key, version in
            guard !deleted.contains(key), send[key] == nil else { return false }
            guard let copy = here[key] else { return true }
            return copy != nil && copy != version
        }
        return Work(delete: deleted.sorted(), send: send.keys.sorted(), fetch: fetch.keys.sorted())
    }

    /// Takes the account's news, and answers the files deleted on another phone.
    func take(_ stamps: [KeptRecord.FileStamp]) -> [String] {
        var files = onAccount
        var gone: [String] = []
        for stamp in stamps {
            if stamp.version == nil, files[stamp.key] != nil || held[stamp.key] != nil { gone.append(stamp.key) }
            files[stamp.key] = stamp.version
        }
        onAccount = files
        for key in gone { held[key] = nil }
        return gone
    }

    /// The account and this phone now hold the same file.
    func agree(_ key: String, version: String) {
        onAccount[key] = version
        held[key] = version
    }

    /// The lifter deleted it: the account's copy goes with the next pass.
    func delete(_ key: String) {
        guard !deleted.contains(key) else { return }
        deleted.append(key)
    }

    /// The account no longer has it.
    func recordDeleted(_ key: String) {
        deleted.removeAll { $0 == key }
        onAccount[key] = nil
        held[key] = nil
    }

    /// A new profile photo in place of one deleted a moment ago.
    func keep(_ key: String) { deleted.removeAll { $0 == key } }

    func forget() {
        for key in [Self.filesKey, Self.heldKey, Self.deletedKey] { defaults.removeObject(forKey: key) }
    }
}
