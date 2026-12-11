import Foundation
import SwiftData
import Training
import os

/// The lifter's own record, their preferences and gyms: made at the end of
/// onboarding's required questions, filled in by its skippable steps, then
/// edited from Settings. Every write saves at once.
@MainActor
public struct Profile {
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// The lifter on this phone, once onboarding has made one.
    public func current() -> Athlete? {
        var descriptor = FetchDescriptor<Athlete>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// How the lifter signed in: the email they typed, or their Apple account.
    public struct Account: Hashable, Sendable {
        public var email: String?
        public var appleUserID: String?

        public init(email: String?, appleUserID: String?) {
            self.email = email
            self.appleUserID = appleUserID
        }
    }

    /// Makes the lifter's record from sign-in and the two required answers.
    @discardableResult
    public func create(name: String, account: Account, goal: Goal, experience: Experience) -> Athlete {
        if let existing = current() {
            existing.goal = goal
            existing.experience = experience
            if !name.isEmpty { existing.displayName = name }
            save()
            return existing
        }
        let athlete = Athlete(
            displayName: String(name.trimmingCharacters(in: .whitespaces).prefix(40)),
            email: account.email,
            appleUserID: account.appleUserID,
            signIn: account.appleUserID == nil ? .email : .apple,
            goal: goal,
            experience: experience
        )
        context.insert(athlete)
        athlete.preferences = Preferences()
        athlete.gyms = [Gym(name: GymType.commercial.title, kind: .commercial, isDefault: true)]
        save()
        return athlete
    }

    /// The athlete's preferences, made if an older record has none.
    public func preferences(of athlete: Athlete) -> Preferences {
        if let preferences = athlete.preferences { return preferences }
        let made = Preferences()
        athlete.preferences = made
        save()
        return made
    }

    /// The default gym, made if the athlete has none.
    public func defaultGym(of athlete: Athlete) -> Gym {
        if let gym = athlete.defaultGym { return gym }
        let made = Gym(name: GymType.commercial.title, kind: .commercial, isDefault: true)
        athlete.gyms.append(made)
        save()
        return made
    }

    // MARK: Setup

    /// Moves onboarding past a step, whether it was answered or skipped.
    /// After the last step, setup is finished and the tabs open.
    public func finish(_ step: SetupStep, for athlete: Athlete) {
        athlete.setupStep = step.next
        save()
    }

    /// Show the welcome again: setup reopens on its first step. Nothing is deleted.
    public func replaySetup(for athlete: Athlete) {
        athlete.setupStep = .first
        save()
    }

    // MARK: Gyms

    /// Sets where they train from onboarding's first question. "Both" keeps a
    /// commercial gym as the default and adds a home gym.
    public func setGyms(commercial: Bool, home: Bool, for athlete: Athlete) {
        let primary = defaultGym(of: athlete)
        let kind: GymType = commercial ? .commercial : .home
        if primary.name == GymType.commercial.title || primary.name == GymType.home.title {
            primary.name = kind.title
            primary.equipment = Set(kind.equipment)
            primary.dumbbellMaxLb = kind == .home ? 50 : 100
        }
        let hasHome = athlete.gyms.contains { $0.name == GymType.home.title && !$0.isDefault }
        if commercial, home, !hasHome {
            athlete.gyms.append(Gym(name: GymType.home.title, kind: .home, isDefault: false))
        }
        save()
    }

    /// Adds a gym; the first one becomes the default.
    @discardableResult
    public func addGym(named name: String, kind: GymType, for athlete: Athlete) -> Gym {
        let gym = Gym(name: String(name.prefix(40)), kind: kind, isDefault: athlete.gyms.isEmpty)
        athlete.gyms.append(gym)
        save()
        return gym
    }

    /// Makes this gym the one suggested weights snap to.
    public func makeDefault(_ gym: Gym, for athlete: Athlete) {
        for other in athlete.gyms { other.isDefault = other.id == gym.id }
        save()
    }

    /// Removes a gym. The last one stays: suggestions always need somewhere to snap to.
    public func remove(_ gym: Gym, from athlete: Athlete) {
        guard athlete.gyms.count > 1 else { return }
        let wasDefault = gym.isDefault
        athlete.gyms.removeAll { $0.id == gym.id }
        context.delete(gym)
        if wasDefault, let first = athlete.gyms.min(by: { $0.createdAt < $1.createdAt }) { first.isDefault = true }
        save()
    }

    // MARK: Limits

    /// Adds or replaces a limit by id.
    public func save(_ limit: TrainingLimit, for athlete: Athlete) {
        var limits = athlete.limits
        if let index = limits.firstIndex(where: { $0.id == limit.id }) {
            limits[index] = limit
        } else {
            limits.append(limit)
        }
        athlete.limits = Array(limits.prefix(20))
        save()
    }

    public func remove(_ limit: TrainingLimit, from athlete: Athlete) {
        athlete.limits.removeAll { $0.id == limit.id }
        save()
    }

    // MARK: AI connections

    /// Connected AI apps, oldest first; disconnected ones are left out.
    public func connections() -> [AIConnection] {
        let descriptor = FetchDescriptor<AIConnection>(
            predicate: #Predicate { $0.revokedAt == nil },
            sortBy: [SortDescriptor(\.connectedAt)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Records the answer to the one-time auto-accept offer.
    public func answerAutoAcceptOffer(_ accept: Bool, for connection: AIConnection) {
        connection.autoAcceptSessionTweaks = accept
        connection.offeredAutoAccept = true
        save()
    }

    /// Disconnects an AI. What it did stays attributed to it.
    public func disconnect(_ connection: AIConnection, at date: Date = .now) {
        connection.revokedAt = date
        connection.autoAcceptSessionTweaks = false
        save()
    }

    // MARK: Account

    /// Deletes everything on this phone: workouts, programs, connections and the
    /// profile. Onboarding opens again. Each row is deleted through the context,
    /// so every query on screen sees it go.
    public func deleteEverything() {
        for model in TopsetSchemaV1.models {
            deleteAll(model)
        }
        // Not through save(): deleting this phone's copy is not a change to send.
        commit()
    }

    private func deleteAll<Model: PersistentModel>(_ type: Model.Type) {
        let rows = (try? context.fetch(FetchDescriptor<Model>())) ?? []
        for row in rows { context.delete(row) }
    }

    /// Saves, and queues what changed for the server: the profile, settings
    /// and gyms whole, a connection's switches, and Disconnect.
    public func save() {
        enqueueChanges()
        commit()
    }

    func enqueueChanges() {
        let written = context.insertedModelsArray + context.changedModelsArray
        let deleted = context.deletedModelsArray
        for model in written {
            switch model {
            case let athlete as Athlete: Outbox.enqueue(.putProfile, recordID: athlete.id, in: context)
            case let preferences as Preferences: Outbox.enqueue(.putSettings, recordID: preferences.id, in: context)
            case let gym as Gym: Outbox.enqueue(.putGym, recordID: gym.id, in: context)
            case let connection as AIConnection:
                let kind: OutboxEntry.Kind = connection.isActive ? .putConnection : .deleteConnection
                Outbox.enqueue(kind, recordID: connection.id, in: context)
            default: continue
            }
        }
        for case let gym as Gym in deleted {
            Outbox.enqueue(.deleteGym, recordID: gym.id, in: context)
        }
    }

    private func commit() {
        do {
            try context.save()
        } catch {
            WorkoutLog.log.error("Could not save the profile: \(error.localizedDescription, privacy: .public)")
        }
    }
}
