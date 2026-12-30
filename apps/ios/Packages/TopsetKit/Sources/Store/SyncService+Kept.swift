import APIClient
import Contracts
import Foundation
import SwiftData

/// Everything the lifter has that isn't a workout, a program or a setting:
/// their goals, answers and choices go with each pass, and their profile photo
/// and routes in the background after it. Signing out and back in, or a new phone,
/// finds all of it.
extension SyncService {
    /// One pass: the outbox and what the server has new, then the kept values
    /// beside them, then the profile photo and routes in their own time.
    func exchange(using api: TopsetAPI, as athleteID: AthleteID) async -> SyncEngine.Outcome {
        let outcome = await engine.drain(using: api, athleteID: athleteID)
        guard outcome != .needsSignIn, !Task.isCancelled else { return outcome }
        guard await exchangeKept(using: api) else { return .needsSignIn }
        if !Task.isCancelled { exchangeFiles() }
        return outcome
    }

    public convenience init(
        container: ModelContainer, configuration: SyncConfiguration? = nil, defaults: UserDefaults = .standard
    ) {
        self.init(
            container: container, configuration: configuration, defaults: defaults, folder: KeptFolder(),
            photo: .shared)
    }

    /// Reads what another phone changed, then sends what changed here. The
    /// first read comes before the first send, so a phone just signed in on
    /// never writes over the account. False once the server wants a fresh sign-in.
    func exchangeKept(using api: TopsetAPI, now: Date = .now) async -> Bool {
        do {
            let values = KeptValues(defaults)
            let isDue = values.isDue(at: now)
            if isDue {
                let kept = try await api.kept(since: values.readThrough)
                try Task.checkCancellation()
                await take(kept, into: values, now: now)
            }
            let changes = await keptChanges(rows: isDue || isLeaving)
            for batch in KeptValues.batches(of: changes) {
                try await api.putKept(batch)
                try Task.checkCancellation()
                values.recordSent(batch)
            }
            if !changes.isEmpty {
                Diagnostics.note("kept values sent", area: "sync", ["values": .int(changes.count)])
            }
            return true
        } catch APIError.unauthorized {
            return false
        } catch  where Outbox.isCancellation(error) || Task.isCancelled {
            return true
        } catch {
            Diagnostics.report(error, area: "sync.kept")
            return true
        }
    }

    /// What the account hasn't heard. The change log and imports are gone
    /// through with each read of the account and at sign out, not after every set.
    func keptChanges(rows: Bool) async -> [KeptItemRecord] {
        guard let snapshot = KeptValues(defaults).snapshot() else { return [] }
        return await engine.keptChanges(snapshot, rows: rows)
    }

    private func take(_ kept: KeptRecord, into values: KeptValues, now: Date) async {
        await engine.takeKept(kept.items)
        values.take(kept.items)
        for key in KeptFileList(defaults).take(kept.files) { await removeHere(key) }
        values.recordRead(through: kept.asOf, at: now)
    }

    /// After a restore, tells which workouts came from an import: they arrive
    /// page by page, after the import that brought them. The lifts not begun of
    /// a workout that came back running are read here too, before its plan is made again.
    func linkImports(using api: TopsetAPI) async throws {
        let items = try await api.kept().items
        await engine.takeKept(items.filter { $0.key.hasPrefix(SyncEngine.importKey("")) })
        if let running = defaults.string(forKey: Self.runningKey) {
            KeptValues(defaults).take(items.filter { $0.key == UnstartedLifts.key(running) })
        }
    }

    // MARK: Profile photo and routes

    /// Sends and fetches files in the background, one run at a time, so a
    /// slow one never holds up a set.
    func exchangeFiles() {
        guard filing == nil, let configuration else { return }
        filing = Task { [weak self] in
            await self?.exchangeFiles(using: configuration.api)
            self?.filing = nil
        }
    }

    /// The files signing out now would lose.
    func unsentFiles() async -> Int { KeptFileList(defaults).work(here: await filesHere()).unsent }

    /// - Parameter api: signed in afresh for each file, since a new phone may fetch for longer than a token lasts.
    func exchangeFiles(using api: () async throws -> TopsetAPI) async {
        let list = KeptFileList(defaults)
        // Nothing is known of the account's files before the first read.
        guard KeptValues(defaults).readThrough != nil else { return }
        let work = list.work(here: await filesHere())
        var moved = 0
        do {
            for key in work.delete {
                try await api().putKeptFile(key, bytes: nil)
                try Task.checkCancellation()
                list.recordDeleted(key)
            }
            for key in work.send where !refusedFiles.contains(key) {
                if try await sendFile(key, using: api()) { moved += 1 }
            }
            for key in work.fetch where !refusedFiles.contains(key) {
                if try await fetchFile(key, using: api()) { moved += 1 }
            }
        } catch  where Outbox.isCancellation(error) || Task.isCancelled {
            return
        } catch AuthError.signedOut, APIError.unauthorized {
            status = .needsSignIn
        } catch {
            Diagnostics.report(error, area: "sync.files")
        }
        if moved > 0 { Diagnostics.note("kept files moved", area: "sync", ["files": .int(moved)]) }
    }

    /// False when it can't be read now, or the server has no room for it: then it waits for the next launch.
    private func sendFile(_ key: String, using api: TopsetAPI) async throws -> Bool {
        guard let bytes = key == Self.avatarKey ? photo.jpeg : await folder.bytes(of: key) else { return false }
        do {
            guard bytes.count <= KeptFileRecord.largest else { throw KeptFileTooLarge() }
            try await api.putKeptFile(key, bytes: bytes)
        } catch let refusal where refusal is KeptFileTooLarge || Outbox.failure(for: refusal) == .refused {
            refusedFiles.insert(key)
            Diagnostics.report(refusal, area: "sync.file-refused")
            return false
        }
        try Task.checkCancellation()
        KeptFileList(defaults).agree(key, version: KeptText.version(of: bytes))
        return true
    }

    private func fetchFile(_ key: String, using api: TopsetAPI) async throws -> Bool {
        let list = KeptFileList(defaults)
        guard let bytes = try await api.keptFile(key) else {
            list.recordDeleted(key)
            return false
        }
        try Task.checkCancellation()
        // Deleted here while it was on its way.
        guard !list.deleted.contains(key) else { return false }
        let isWritten: Bool
        if key == Self.avatarKey {
            photo.adopt(bytes)
            isWritten = photo.jpeg == bytes
        } else {
            isWritten = await folder.write(bytes, as: key)
        }
        guard isWritten else {
            refusedFiles.insert(key)
            return false
        }
        list.agree(key, version: KeptText.version(of: bytes))
        return true
    }

    static var avatarKey: String { ProfilePhoto.accountName }

    private func filesHere() async -> [String: String?] {
        var here = await folder.here()
        photo.readIfLocked()
        if let version = photo.version { here[Self.avatarKey] = version }
        return here
    }

    private func removeHere(_ key: String) async {
        if key == Self.avatarKey { photo.remove() } else { await folder.remove(key) }
    }
}

/// A file no request may carry, however small it was made.
private struct KeptFileTooLarge: Error {}

extension SyncService {
    /// Sign out took this phone's copy: goals, answers, choices and what was known of the account.
    public func forgetKept() {
        KeptValues(defaults).forget()
        FeatureSwitches.shared.forget()
    }

    /// Delete all data took the training from the account.
    public func forgetKeptTraining() { KeptValues(defaults).forgetTraining() }
}
