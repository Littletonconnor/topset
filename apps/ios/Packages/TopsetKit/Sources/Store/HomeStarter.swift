import Contracts
import Foundation
import Training

/// Which charts Pinned starts with and grows into, worked out from the log
/// alone. Until the lifter edits Pinned, Topset adds each one once it has
/// something to show; after the first edit it never adds or moves one.
public enum HomeStarter {
    /// What the log holds, for eligibility.
    public struct Facts: Equatable, Sendable {
        /// Days since the first workout.
        public var daysTraining = 0
        public var hasProgram = false
        public var records = 0
        public var sleepNights = 0
        public var weighIns = 0
        public var goals = 0
        /// How many of squat, bench press and deadlift have an estimated max, for Wilks.
        public var wilksLifts = 0

        public init() {}
    }

    /// What Topset adds on its own, in order: a lifter who said advanced, with
    /// at least 36 workouts, reads sets per muscle first. The rest are the lifter's to add.
    static func growth(experience: Experience, workouts: Int) -> [WidgetType] {
        experience == .advanced && workouts >= 36
            ? [.volume, .records, .recovery] : [.records, .volume, .recovery]
    }

    /// An untouched Pinned with every chart that has come to have something to show.
    public static func grown(
        _ items: [HomeItemRecord], experience: Experience, workouts: Int, facts: Facts
    ) -> [HomeItemRecord] {
        let pinned = types(items)
        return items
            + growth(experience: experience, workouts: workouts)
            .filter { !pinned.contains($0) && isEligible($0, facts) }.map(item)
    }

    /// A chart to pin, under an id of its own.
    public static func item(_ type: WidgetType) -> HomeItemRecord {
        .widget(id: "\(type.rawValue)-\(ULID.make())", type: type)
    }

    /// Whether a chart has enough to show.
    public static func isEligible(_ type: WidgetType, _ facts: Facts) -> Bool {
        switch type {
        case .records: facts.records > 0
        case .volume: facts.daysTraining >= 7
        case .program: facts.hasProgram
        case .consistency: facts.daysTraining >= 14
        case .recovery: facts.sleepNights >= 7
        case .bodyweight: facts.weighIns >= 3
        case .goal: facts.goals > 0
        case .wilks: facts.wilksLifts == 3 && facts.weighIns > 0
        }
    }

    /// The charts among the items.
    public static func types(_ items: [HomeItemRecord]) -> Set<WidgetType> {
        Set(items.compactMap { if case .widget(_, let type) = $0 { type } else { nil } })
    }
}
