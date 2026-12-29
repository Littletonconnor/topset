import SwiftData

extension Profile {
    /// Deletes every workout, program, draft, change, note, report, metric,
    /// import and Home card on this phone, and the steps read from Health. The lifter, their preferences,
    /// gyms and AI connections stay, so the next workout starts straight
    /// away. Queued sends for deleted data go too; the profile's stay.
    public func deleteTrainingData(steps: StepDaysFile = StepDaysFile()) {
        steps.remove()
        for model in Self.trainingModels {
            deleteAll(model)
        }
        let queued = Diagnostics.attempt { try context.fetch(FetchDescriptor<OutboxEntry>()) } ?? []
        for entry in queued where !Self.accountSends.contains(entry.kind) {
            context.delete(entry)
        }
        // Not through save(): the server deletes its own copy when asked.
        commit()
    }

    /// The models Delete all data empties: everything but the account.
    static var trainingModels: [any PersistentModel.Type] {
        [
            WorkoutSet.self, WorkoutExercise.self, Workout.self, ExerciseStats.self, ProgramVersion.self, Program.self,
            Proposal.self, ChangeEntry.self, SessionOverride.self, CustomExercise.self, BodyMetric.self,
            SavedReport.self, ImportBatch.self, HomeInsightEvent.self, HomeInsight.self, InsightBlock.self,
            LifterGoal.self, SyncedWorkout.self, UnansweredSave.self, LinkUpload.self,
        ]
    }

    /// Queued sends about the account, which Delete all data keeps. Friends
    /// belong to the account: deleting workouts keeps who your friends are.
    static let accountSends: Set<OutboxEntry.Kind> = [
        .putProfile, .putSettings, .putGym, .deleteGym, .putConnection, .deleteConnection, .putFeedback, .putHomeLayout,
        .putFriendSharing, .removeFriend, .blockFriend, .unblockFriend, .reportFriend,
        .askFriend, .acceptFriendAsk, .declineFriendAsk,
        .declineChallenge, .pauseChallenge, .leaveChallenge, .playChallenge, .putAutomatic, .putPhoto, .deletePhoto,
    ]
}
