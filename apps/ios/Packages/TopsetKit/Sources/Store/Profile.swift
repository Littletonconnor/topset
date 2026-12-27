import Contracts
import Foundation
import SwiftData
import Training
import os

/// The lifter's own record, their preferences and gyms: made as they sign up,
/// on sensible defaults, then edited from Today and Settings. Every write saves at once.
@MainActor
public struct Profile {
    let context: ModelContext
    /// Where the phone is set to, which picks a new lifter's unit.
    let region: Locale

    public init(context: ModelContext, region: Locale = .current) {
        self.context = context
        self.region = region
    }

    /// The lifter on this phone, once onboarding has made one.
    public func current() -> Athlete? {
        var descriptor = FetchDescriptor<Athlete>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// Makes the lifter's record from sign-in alone; `answer` adds what they
    /// train for and how long they have lifted. A lifter already here stays as they are.
    @discardableResult
    public func create(
        name: String, account: Account, goal: Goal? = nil, experience: Experience? = nil
    ) -> Athlete {
        if let existing = current() { return existing }
        let athlete = Athlete(
            id: account.athleteID ?? AthleteID(),
            displayName: String(name.trimmingCharacters(in: .whitespaces).prefix(40)),
            email: account.email,
            appleUserID: account.appleUserID,
            signIn: account.signIn,
            goal: goal,
            experience: experience
        )
        context.insert(athlete)
        let unit = WeightUnit.forRegion(region)
        athlete.preferences = Preferences(units: unit)
        athlete.gyms = [Gym(name: GymType.commercial.title, kind: .commercial, isDefault: true, unit: unit)]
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
        let made = Gym(
            name: GymType.commercial.title, kind: .commercial, isDefault: true, unit: preferences(of: athlete).units)
        athlete.gyms.append(made)
        save()
        return made
    }

    // MARK: The basics

    /// What the lifter trains for and how long they have lifted: from About
    /// you on Today, or the first time a program is found for them.
    public func answer(goal: Goal, experience: Experience, for athlete: Athlete) {
        athlete.goal = goal
        athlete.experience = experience
        athlete.basicsAnswered = true
        save()
        Diagnostics.note("basics answered", area: "onboarding")
    }

    // MARK: Gyms

    /// Sets where they train, from Find my program. "Both" keeps a
    /// commercial gym as the default and adds a home gym.
    public func setGyms(commercial: Bool, home: Bool, for athlete: Athlete) {
        let primary = defaultGym(of: athlete)
        let kind: GymType = commercial ? .commercial : .home
        if primary.name == GymType.commercial.title || primary.name == GymType.home.title {
            primary.name = kind.title
            primary.equipment = Set(kind.equipment)
            let heaviest = preferences(of: athlete).units.standardGym.dumbbells.maxLb
            primary.dumbbellMaxLb = kind == .home ? heaviest / 2 : heaviest
        }
        let hasHome = athlete.gyms.contains { $0.name == GymType.home.title && !$0.isDefault }
        if commercial, home, !hasHome {
            athlete.gyms.append(
                Gym(name: GymType.home.title, kind: .home, isDefault: false, unit: preferences(of: athlete).units))
        }
        save()
    }

    /// Adds a gym; the first one becomes the default.
    @discardableResult
    public func addGym(named name: String, kind: GymType, for athlete: Athlete) -> Gym {
        let gym = Gym(
            name: String(name.prefix(40)), kind: kind, isDefault: athlete.gyms.isEmpty,
            unit: preferences(of: athlete).units)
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

    func deleteAll<Model: PersistentModel>(_ type: Model.Type) {
        let rows = Diagnostics.attempt { try context.fetch(FetchDescriptor<Model>()) } ?? []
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

    func commit() {
        do {
            try context.save()
        } catch {
            WorkoutLog.log.error("Could not save the profile: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "profile.save")
        }
    }
}
