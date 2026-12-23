import Contracts
import Foundation
import SwiftData
import Training

/// What the server holds for a lifter signing in again: their profile,
/// settings (nil if no phone sent any) and gyms.
public struct ReturningLifter: Sendable {
    public var profile: AthleteProfileRecord
    public var settings: SettingsRecord?
    public var gyms: [GymRecord]

    public init(profile: AthleteProfileRecord, settings: SettingsRecord?, gyms: [GymRecord]) {
        self.profile = profile
        self.settings = settings
        self.gyms = gyms
    }
}

/// Signing in to an account that already has a profile: the lifter, their
/// settings and gyms come back from the server, and setup is skipped.
extension Profile {
    /// Writes a returning lifter onto the phone with setup finished, so the
    /// tabs open. A signed-in lifter already on this phone stays as they are.
    /// One who started without an account takes the account's profile,
    /// settings and gyms in place of this phone's, and keeps every workout.
    /// What came from the server isn't sent back; a setting or gym it lacked
    /// is made here and sent.
    @discardableResult
    public func restore(_ restored: ReturningLifter, account: Account, signIn: Athlete.SignIn) -> Athlete {
        let id = (account.athleteID ?? AthleteID()).rawValue
        let athlete: Athlete
        if let existing = current() {
            guard !existing.hasAccount else { return existing }
            forgetPhoneProfile(of: existing)
            existing.id = id
            athlete = existing
        } else {
            athlete = Athlete(id: id)
            context.insert(athlete)
        }
        athlete.update(from: restored.profile)
        athlete.email = account.email
        athlete.appleUserID = account.appleUserID
        athlete.signInRaw = signIn.rawValue
        athlete.setupStep = nil
        if let settings = restored.settings {
            athlete.preferences = Preferences(restoring: settings)
        }
        athlete.gyms = restored.gyms.map(Gym.init(restoring:))
        if athlete.gyms.contains(where: \.isDefault) == false, let first = athlete.gyms.first {
            first.isDefault = true
        }
        commit()
        // Made here only when the server had none, so they go up as new.
        _ = preferences(of: athlete)
        _ = defaultGym(of: athlete)
        Diagnostics.note(
            "profile restored", area: "auth",
            ["gyms": .int(restored.gyms.count), "has_settings": .bool(restored.settings != nil)])
        return athlete
    }
}

extension Athlete {
    func update(from record: AthleteProfileRecord) {
        displayName = record.displayName
        tz = record.tz
        experienceRaw = record.experience
        goalRaw = record.goal
        goalNote = record.goalNote
        trainingDaysRaw = record.schedule.days
        sessionMinutes = record.schedule.sessionMinutes
        limits = record.constraints.map { TrainingLimit(area: $0.area, note: $0.note, since: $0.since) }
        exerciseNotes = Dictionary(record.exerciseNotes.map { ($0.exerciseID, $0.note) }) { _, last in last }
        bodyweightLb = record.bodyweightLb
        birthYear = record.birthYear
        sexRaw = record.sex
    }
}

extension Preferences {
    convenience init(restoring record: SettingsRecord) {
        self.init(id: record.id.rawValue)
        restCompoundSeconds = record.restCompoundS
        restAccessorySeconds = record.restAccessoryS
        restAutostart = record.restAutostart
        rpePromptRaw = record.rpePrompt
        progressionRaw = record.progressionKind
        stepBarbellLb = record.steps.barbell
        stepDumbbellLb = record.steps.dumbbell
        stepMachineLb = record.steps.machine
        stepCableLb = record.steps.cable
        suggestWarmups = record.suggestWarmups
        keepAwake = record.keepAwake
        appearanceRaw = record.appearance
        hapticsRaw = record.haptics
        sounds = record.sounds
        notifyRestDone = record.notify.restDone
        notifyAIDrafts = record.notify.aiDrafts
        notifyReminder = record.notify.reminder
        reminderMinutes = record.notify.reminderTime.flatMap(Self.minutes(localTime:))
        notifyStillRunning = record.notify.stillRunning
        notifyNewBests = record.notify.newBests
        notifyWeeklySummary = record.notify.weeklySummary
        notifyChallengeResults = record.notify.challengeResults
        liveActivity = record.liveActivity
        unitsRaw = record.units
        // The system prompts belong to this phone: ask again here.
        askedForHealth = false
        askedForNotifications = false
    }

    /// 450 for "07:30"; nil for anything else.
    static func minutes(localTime: String) -> Int? {
        let parts = localTime.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, (0..<24).contains(parts[0]), (0..<60).contains(parts[1]) else { return nil }
        return parts[0] * 60 + parts[1]
    }
}

extension Gym {
    convenience init(restoring record: GymRecord) {
        self.init(id: record.id.rawValue)
        name = record.name
        isDefault = record.isDefault
        barLb = record.barLb
        platesLb = record.platesLb
        dumbbellMinLb = record.dumbbells.minLb
        dumbbellMaxLb = record.dumbbells.maxLb
        dumbbellStepLb = record.dumbbells.stepLb
        machineStepLb = record.machineStepLb
        equipmentRaw = record.equipment
        ownEquipment = record.ownEquipment ?? []
    }
}
