import APIClient
import Contracts
import Foundation
import SwiftData
import Training
import os

/// Reading programs and custom exercises back from the server: a phone
/// restoring, or an override an AI's auto-accepted adjustment made. The phone
/// stays the source of truth for what it already holds.
extension SyncEngine {
    /// How often programs and exercises are read: they change on the phone,
    /// so the server rarely has news.
    static let libraryInterval: TimeInterval = 15 * 60

    /// One day's change an AI made and the server accepted, new to this phone, or one undone elsewhere.
    struct PulledChange: Sendable, Equatable {
        var programID: String
        var week: Int
        var dayKey: String
        var changes: [AdjustOp]
        /// A workout started after this opened with it.
        var arrivedAt: Date
        var isUndone = false
    }

    /// The changes to a day that arrived since the last call.
    func takePulledChanges() -> [PulledChange] {
        defer { pulledChanges = [] }
        return pulledChanges
    }

    func pullLibrary(using api: TopsetAPI, now: Date) async throws {
        if let pulledLibraryAt, now.timeIntervalSince(pulledLibraryAt) < Self.libraryInterval { return }
        let exercises = try await api.customExercises()
        let programs = try await api.programs()
        mergeExercises(exercises)
        mergePrograms(programs, at: now)
        pulledLibraryAt = now
    }

    private func mergeExercises(_ records: [CustomExerciseRecord]) {
        var local = Set(
            (Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<CustomExercise>()) } ?? []).map(\.id))
        // One deleted here whose delete hasn't reached the server yet stays deleted.
        local.formUnion(pendingRecordIDs(.deleteExercise))
        let added = records.filter { !local.contains($0.id.rawValue) }.compactMap { CustomExercise($0) }
        for exercise in added {
            modelContext.insert(exercise)
        }
        Catalog.register(added.map(\.exercise))
    }

    /// Brings the phone's programs in line with the server's list. One deleted
    /// here whose delete is still queued stays deleted, and one the server no
    /// longer lists, after it heard all of it, was deleted and goes here too.
    func mergePrograms(_ records: [ProgramRecord], at date: Date) {
        let deleting = pendingRecordIDs(.deleteProgram)
        let uploading = pendingRecordIDs(.putProgram)
        let listed = Set(records.map(\.program.id.rawValue))
        var local = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<Program>()) } ?? []
        let log = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<ChangeEntry>()) } ?? []
        let gone = local.filter {
            !listed.contains($0.id) && !uploading.contains($0.id) && $0.isAllSent(changes: log)
        }
        for program in gone {
            modelContext.delete(program)
        }
        if !gone.isEmpty {
            Self.log.info("Removed \(gone.count, privacy: .public) programs deleted on the server")
        }
        local.removeAll { program in gone.contains { $0.id == program.id } }
        let byID = Dictionary(local.map { ($0.id, $0) }) { first, _ in first }
        var hasActive = local.contains { $0.status == .active }
        for record in records where !deleting.contains(record.program.id.rawValue) {
            let held = byID[record.program.id.rawValue]
            let program = held ?? insertProgram(record.program, canBeActive: !hasActive)
            hasActive = hasActive || program.status == .active
            let arrived = merge(record, into: program, at: date)
            // A phone getting the whole program back hears nothing new.
            if held != nil { pulledChanges += arrived }
        }
        save()
    }

    /// The records with a change of this kind still waiting to be sent.
    func pendingRecordIDs(_ kind: OutboxEntry.Kind) -> Set<String> {
        let raw = kind.rawValue
        let pending = FetchDescriptor<OutboxEntry>(predicate: #Predicate { $0.kindRaw == raw })
        return Set((Diagnostics.attempt { try modelContext.fetch(pending) } ?? []).map(\.recordID))
    }

    /// A program this phone has never held. It is active only when the phone has none active.
    private func insertProgram(_ header: ProgramRecord.Header, canBeActive: Bool) -> Program {
        let program = Program(
            id: header.id.rawValue, name: header.name, goal: Goal(rawValue: header.goal) ?? .general,
            origin: Self.authorName(header.createdBy, fallback: header.origin == .ai ? "AI" : Actor.you.name),
            startedOn: header.startedOn ?? LocalDate.string(for: header.createdAt), at: header.createdAt)
        program.resumes = header.resumes ?? []
        program.phase = header.phase
        switch header.status {
        case .active: program.status = canBeActive ? Program.Status.active : Program.Status.inactive
        case .inactive:
            // Accepted for a later day on another phone: it still waits for that day.
            // A later phase waits until the one before it is over, whatever the date.
            let isAhead = program.startedOn > LocalDate.string(for: .now) || (header.phase?.number ?? 1) > 1
            let waits = header.endedOn == nil && isAhead
            program.status = waits ? .waiting : .inactive
        case .ended: program.status = .ended
        }
        modelContext.insert(program)
        return program
    }

    /// The name the change log shows for who made something the server holds: the AI's own name
    /// ("Claude"), an import's, or the fallback when the lifter saved it or the server didn't say.
    static func authorName(_ actor: Actor?, fallback: String) -> String {
        guard let actor, actor.kind != .user else { return fallback }
        return actor.name
    }

    /// Returns the AI's changes to one day that are new here, and those undone elsewhere.
    private func merge(_ record: ProgramRecord, into program: Program, at date: Date) -> [PulledChange] {
        var arrived: [PulledChange] = []
        let versionIDs = Set(program.versions.map(\.id))
        for version in record.versions where !versionIDs.contains(version.id.rawValue) {
            let plan = version.plan(name: record.program.name, goal: record.program.goal, startOn: program.startedOn)
            let author = Self.authorName(version.createdBy, fallback: version.proposalID == nil ? Actor.you.name : "AI")
            let copy = ProgramVersion(
                id: version.id.rawValue, number: version.number, plan: plan,
                authorName: author,
                summary: "Version \(version.number)", reason: version.reason,
                effectiveFromWeek: version.effectiveFromWeek, editedByUser: version.editedByUser,
                proposalID: version.proposalID?.rawValue, at: version.createdAt)
            copy.sentAt = date
            copy.program = program
            modelContext.insert(copy)
        }
        let overrides = Dictionary(program.overrides.map { ($0.id, $0) }) { first, _ in first }
        for stored in record.overrides {
            if let existing = overrides[stored.id.rawValue] {
                // A change still waiting to reach the server wins over what it holds.
                guard existing.sentAt != nil, existing.deletedAt == nil, stored.deletedAt != nil else { continue }
                existing.deletedAt = stored.deletedAt
                arrived.append(
                    PulledChange(
                        programID: program.id, week: existing.week, dayKey: existing.dayKey,
                        changes: existing.changes, arrivedAt: .now, isUndone: true))
                continue
            }
            let copy = SessionOverride(
                id: stored.id.rawValue, week: stored.week, dayKey: stored.dayKey, changes: stored.changes,
                proposalID: stored.proposalID?.rawValue, at: stored.createdAt)
            copy.deletedAt = stored.deletedAt
            copy.sentAt = date
            copy.program = program
            modelContext.insert(copy)
            guard stored.proposalID != nil, stored.deletedAt == nil else { continue }
            arrived.append(
                PulledChange(
                    programID: program.id, week: stored.week, dayKey: stored.dayKey, changes: stored.changes,
                    arrivedAt: .now))
        }
        return arrived
    }
}
