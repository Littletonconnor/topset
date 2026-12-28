import Contracts
import Foundation

/// The lifter's goals, answers and choices that live outside the database,
/// kept in step with their account. Features save them as they always did;
/// each sync pass compares what is here with what was last sent, so nothing
/// has to remember to queue a change.
struct KeptValues {
    /// What the account holds of each name, as `KeptText.version` gives it.
    static let sentKey = "kept.sent"
    /// `as_of` of the last read.
    static let readThroughKey = "kept.readThrough"
    static let readAtKey = "kept.readAt"
    /// Names from the database the lifter took away, such as an import undone, still to be said.
    static let takenBackKey = "kept.takenBack"
    /// What stands for a value the lifter took away.
    static let gone = "-"
    /// How often the account is read for what another phone changed.
    static let readInterval: TimeInterval = 5 * 60

    let defaults: UserDefaults

    init(_ defaults: UserDefaults = .standard) { self.defaults = defaults }

    var readThrough: String? { defaults.string(forKey: Self.readThroughKey) }

    func isDue(at now: Date) -> Bool {
        guard readThrough != nil else { return true }
        return abs(now.timeIntervalSince1970 - defaults.double(forKey: Self.readAtKey)) >= Self.readInterval
    }

    func recordRead(through asOf: String, at now: Date) {
        defaults.set(asOf, forKey: Self.readThroughKey)
        defaults.set(now.timeIntervalSince1970, forKey: Self.readAtKey)
    }

    // MARK: Going up

    /// The lifter's values and what the account has of them, lifted out in
    /// one step so the comparing can happen off the main actor.
    struct Snapshot: Sendable {
        /// The values as one property list, the form they are already in.
        let values: Data
        let sent: [String: String]
        let takenBack: [String]
    }

    func snapshot() -> Snapshot? {
        let here = defaults.dictionaryRepresentation().filter { KeptKeys.isKept($0.key) }
        let values = Diagnostics.attempt {
            try PropertyListSerialization.data(fromPropertyList: here, format: .binary, options: 0)
        }
        return values.map { Snapshot(values: $0, sent: sent, takenBack: takenBack) }
    }

    /// What changed since the account last heard, with `rows` from the database beside the values.
    func changes(and rows: [KeptItemRecord] = []) -> [KeptItemRecord] { snapshot()?.changes(and: rows) ?? [] }

    /// The changes split so each request stays well under the server's largest.
    static func batches(of items: [KeptItemRecord]) -> [[KeptItemRecord]] {
        var batches: [[KeptItemRecord]] = []
        var room = 0
        for item in items {
            let size = (item.value?.utf8.count ?? 0) + item.key.utf8.count
            if let last = batches.indices.last, size <= room, batches[last].count < KeptItemsRecord.limit {
                batches[last].append(item)
                room -= size
            } else {
                batches.append([item])
                room = 500_000 - size
            }
        }
        return batches
    }

    func recordSent(_ items: [KeptItemRecord]) {
        guard !items.isEmpty else { return }
        var sent = sent
        for item in items { sent[item.key] = Self.stamp(item) }
        defaults.set(sent, forKey: Self.sentKey)
        let said = Set(items.map(\.key))
        if !takenBack.isEmpty { defaults.set(takenBack.filter { !said.contains($0) }, forKey: Self.takenBackKey) }
    }

    /// A row's own delete, which its absence alone never says: a phone set up
    /// from a backup may have lost its database and not this.
    func takeBack(_ key: String) { defaults.set(takenBack + [key], forKey: Self.takenBackKey) }

    // MARK: Coming down

    /// Writes what the account holds over what is here, and leaves a value the
    /// lifter changed since it was last sent: that one goes up instead. On a
    /// phone that never sent a value, the account's wins.
    func take(_ items: [KeptItemRecord]) {
        let sent = sent
        var taken: [KeptItemRecord] = []
        for item in items where KeptKeys.isKept(item.key) {
            let here = defaults.object(forKey: item.key).flatMap { KeptText.text(of: $0) }
            if let last = sent[item.key], last != (here.map { KeptText.version(of: $0) } ?? Self.gone) { continue }
            if let text = item.value {
                guard let value = KeptText.value(of: text) else { continue }
                if text != here { defaults.set(value, forKey: item.key) }
            } else {
                defaults.removeObject(forKey: item.key)
            }
            taken.append(item)
        }
        recordSent(taken)
    }

    // MARK: Leaving

    /// The account is leaving this phone, so the next lifter finds none of it.
    func forget() {
        for key in names() { defaults.removeObject(forKey: key) }
        forgetAccount()
    }

    /// The lifter deleted their training, which took all of this from the
    /// account. How they like the app stays here, and goes up again.
    func forgetTraining() {
        for key in names() where KeptKeys.isTraining(key) { defaults.removeObject(forKey: key) }
        for key in [Self.sentKey, Self.readThroughKey, Self.takenBackKey] { defaults.removeObject(forKey: key) }
    }

    /// What this phone knew of the account; the next read asks for all of it.
    func forgetAccount() {
        for key in [Self.sentKey, Self.readThroughKey, Self.readAtKey, Self.takenBackKey] {
            defaults.removeObject(forKey: key)
        }
        KeptFileList(defaults).forget()
    }

    private var sent: [String: String] { defaults.dictionary(forKey: Self.sentKey) as? [String: String] ?? [:] }

    private var takenBack: [String] { defaults.stringArray(forKey: Self.takenBackKey) ?? [] }

    private static func stamp(_ item: KeptItemRecord) -> String {
        item.value.map { KeptText.version(of: $0) } ?? gone
    }

    /// The lifter's names with something under them, those that carry an id included.
    private func names() -> [String] { defaults.dictionaryRepresentation().keys.filter(KeptKeys.isKept) }
}

extension KeptValues.Snapshot {
    /// What changed since the account last heard, with `rows` from the database
    /// beside the values. Reads, writes out and stamps every value, so sync calls it off the main actor.
    func changes(and rows: [KeptItemRecord]) -> [KeptItemRecord] {
        let read = Diagnostics.attempt {
            try PropertyListSerialization.propertyList(from: values, format: nil) as? [String: Any]
        }
        // Unread is not the same as taken away: say nothing.
        guard let table = read ?? nil else { return [] }
        let here = table.compactMapValues { KeptText.text(of: $0) }
        let now = here.map { KeptItemRecord(key: $0.key, value: $0.value) } + rows
        let changed = now.filter { item in
            guard let value = item.value, value.count <= KeptItemRecord.longest else { return false }
            return sent[item.key] != KeptText.version(of: value)
        }
        let taken = sent.filter { KeptKeys.isKept($0.key) && here[$0.key] == nil && $0.value != KeptValues.gone }
            .map { KeptItemRecord(key: $0.key, value: nil) }
        let back = takenBack.map { KeptItemRecord(key: $0, value: nil) }
        return (changed.filter { !takenBack.contains($0.key) } + taken + back).sorted { $0.key < $1.key }
    }
}
