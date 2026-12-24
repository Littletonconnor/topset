import Foundation

/// The notification switches, one per kind Topset sends.
extension SettingsRecord {
    public struct Notify: Codable, Hashable, Sendable {
        public var restDone: Bool
        public var aiDrafts: Bool
        public var reminder: Bool
        /// "07:30", or nil for none.
        public var reminderTime: String?
        public var stillRunning: Bool
        public var newBests: Bool
        public var weeklySummary: Bool
        /// "Your week with Alex is over"; on when a server from before it sends none.
        public var challengeResults: Bool

        public init(
            restDone: Bool, aiDrafts: Bool, reminder: Bool, reminderTime: String?, stillRunning: Bool,
            newBests: Bool, weeklySummary: Bool, challengeResults: Bool = true
        ) {
            self.restDone = restDone
            self.aiDrafts = aiDrafts
            self.reminder = reminder
            self.reminderTime = reminderTime
            self.stillRunning = stillRunning
            self.newBests = newBests
            self.weeklySummary = weeklySummary
            self.challengeResults = challengeResults
        }

        enum CodingKeys: String, CodingKey {
            case reminder
            case restDone = "rest_done"
            case aiDrafts = "ai_drafts"
            case reminderTime = "reminder_time"
            case stillRunning = "still_running"
            case newBests = "new_bests"
            case weeklySummary = "weekly_summary"
            case challengeResults = "challenge_results"
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            restDone = try container.decode(Bool.self, forKey: .restDone)
            aiDrafts = try container.decode(Bool.self, forKey: .aiDrafts)
            reminder = try container.decode(Bool.self, forKey: .reminder)
            reminderTime = try container.decodeIfPresent(String.self, forKey: .reminderTime)
            stillRunning = try container.decode(Bool.self, forKey: .stillRunning)
            newBests = try container.decode(Bool.self, forKey: .newBests)
            weeklySummary = try container.decode(Bool.self, forKey: .weeklySummary)
            challengeResults = try container.decodeIfPresent(Bool.self, forKey: .challengeResults) ?? true
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(restDone, forKey: .restDone)
            try container.encode(aiDrafts, forKey: .aiDrafts)
            try container.encode(reminder, forKey: .reminder)
            try container.encode(reminderTime, forKey: .reminderTime)
            try container.encode(stillRunning, forKey: .stillRunning)
            try container.encode(newBests, forKey: .newBests)
            try container.encode(weeklySummary, forKey: .weeklySummary)
            try container.encode(challengeResults, forKey: .challengeResults)
        }
    }
}
