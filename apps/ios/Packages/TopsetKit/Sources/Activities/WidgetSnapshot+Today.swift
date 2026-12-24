import Foundation

extension WidgetSnapshot {
    /// The workout running now, as Next workout shows it.
    public nonisolated struct Running: Codable, Hashable, Sendable {
        public var name: String
        public var startedAt: Date
        public var setsDone: Int
        public var setsTotal: Int
        /// The exercise of the next set.
        public var exerciseID: String?
        public var exercise: String?
        /// "Set 2 of 3".
        public var setText: String?
        /// "315 × 5".
        public var figure: String?

        public init(
            name: String, startedAt: Date, setsDone: Int, setsTotal: Int, exerciseID: String?, exercise: String?,
            setText: String?, figure: String?
        ) {
            self.name = name
            self.startedAt = startedAt
            self.setsDone = setsDone
            self.setsTotal = setsTotal
            self.exerciseID = exerciseID
            self.exercise = exercise
            self.setText = setText
            self.figure = figure
        }
    }

    /// A workout finished the day the snapshot was written.
    public nonisolated struct Done: Codable, Hashable, Sendable {
        public var name: String
        /// "13 sets · 44 min".
        public var detail: String
        /// "315 × 5".
        public var topSet: String?
        /// The local day it was done, "2026-12-11".
        public var localDate: String?

        public init(name: String, detail: String, topSet: String?, localDate: String? = nil) {
            self.name = name
            self.detail = detail
            self.topSet = topSet
            self.localDate = localDate
        }
    }
}
