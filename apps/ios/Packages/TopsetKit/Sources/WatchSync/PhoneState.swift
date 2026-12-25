import Foundation
import Training

/// Everything the phone tells the Watch, whole each time, so the newest one is all that matters.
public struct PhoneState: Codable, Hashable, Sendable {
    /// What Start would start.
    public struct Today: Codable, Hashable, Sendable {
        public var name: String
        /// The lifts, in order.
        public var lifts: [String]

        public init(name: String, lifts: [String]) {
            self.name = name
            self.lifts = lifts
        }
    }

    /// The new bests of the workout just finished, once the phone has worked them out.
    public struct Finished: Codable, Hashable, Sendable {
        public var workoutID: String
        /// "Back squat", one per lift with a new best.
        public var bests: [String]

        public init(workoutID: String, bests: [String]) {
            self.workoutID = workoutID
            self.bests = bests
        }
    }

    public var sentAt: Date
    /// The last command the phone has from each Watch.
    public var received: [String: Int]
    public var unit: WeightUnit
    public var countsRepsLeft: Bool
    public var gym: GymInput
    public var today: Today?
    public var workout: WorkoutCopy?
    public var finished: Finished?

    public init(sentAt: Date, received: [String: Int], unit: WeightUnit, countsRepsLeft: Bool, gym: GymInput) {
        self.sentAt = sentAt
        self.received = received
        self.unit = unit
        self.countsRepsLeft = countsRepsLeft
        self.gym = gym
    }

    /// True when `other` says the same, whenever each was sent.
    public func says(_ other: PhoneState) -> Bool {
        var same = other
        same.sentAt = sentAt
        return same == self
    }
}
