import Contracts
import Foundation
import Training

/// The one thing holding the lifter back after a week, and what one tap does about it.
public struct CoachAdvice: Codable, Hashable, Sendable {
    public var answer: CoachAnswer
    public var fix: CoachFix

    public init(_ answer: CoachAnswer, fix: CoachFix) {
        self.answer = answer
        self.fix = fix
    }

    /// Weeks a fix gets to work before the lift is judged again.
    public static let proofWeeks = 2

    /// The set that shows the fix is working: one more rep than the lift is
    /// stuck at. Nil when the fix takes the lift out, or no lift is stuck.
    public var proof: GoalSet? {
        switch answer.kind {
        case .moreSets, .stoppingEarly, .shortRest, .shortSleep, .moreCardio:
            answer.set.map { GoalSet(loadLb: $0.loadLb, reps: $0.reps + 1) }
        case .limit, .missed, .gap, .tired, .newLift: nil
        }
    }
}

/// What the lifter said to each answer, kept with their account: a fix gets two
/// weeks to work, and an answer turned down twice stops coming back.
public struct CoachMemory: Codable, Sendable {
    /// A fix the lifter took, with the change-log lines that undo it.
    public struct Taken: Codable, Hashable, Sendable {
        public var programID: String
        public var week: Int
        public var at: Date
        public var advice: CoachAdvice
        var entryIDs: [String]
    }

    static let key = "coach.memory"
    static let day: TimeInterval = 86_400
    /// A muscle given a fix is left alone this long, so the fix has time to show.
    static let quiet = TimeInterval(CoachAdvice.proofWeeks * 7) * day
    /// Turned down this often, an answer stays away for the rest of the program.
    static let enough = 2

    var taken: [Taken] = []
    /// Times each answer was turned down, by program and answer.
    var turnedDown: [String: Int] = [:]

    static func read(_ defaults: UserDefaults) -> CoachMemory {
        guard let data = defaults.data(forKey: key) else { return CoachMemory() }
        return Diagnostics.attempt { try JSONDecoder().decode(CoachMemory.self, from: data) } ?? CoachMemory()
    }

    func save(_ defaults: UserDefaults) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(self) }) else { return }
        defaults.set(data, forKey: Self.key)
    }

    func fix(programID: String, week: Int) -> Taken? {
        taken.last { $0.programID == programID && $0.week == week }
    }

    /// Muscles whose fix is still being given time.
    func waiting(at date: Date) -> [MuscleGroup] {
        taken.filter { date.timeIntervalSince($0.at) < Self.quiet }.compactMap(\.advice.answer.group)
    }

    /// Answers to leave out: turned down for good, or sleep and cardio while
    /// the fix taken for them has time to show.
    func declined(programID: String, at date: Date) -> [String] {
        let prefix = Self.downKey(programID, "")
        let keys = turnedDown.filter { $0.key.hasPrefix(prefix) && $0.value >= Self.enough }
            .map { String($0.key.dropFirst(prefix.count)) }
        let habits = taken.filter {
            date.timeIntervalSince($0.at) < Self.quiet && [.shortSleep, .moreCardio].contains($0.advice.answer.kind)
        }
        return Set(keys + habits.map(\.advice.answer.key)).sorted()
    }

    static func downKey(_ programID: String, _ answer: String) -> String { "\(programID)|\(answer)" }
}

extension CoachMemory {
    /// Leaves out a fix that an earlier version gave and this one doesn't, and keeps the rest.
    public init(from decoder: any Decoder) throws {
        let memory = try decoder.container(keyedBy: CodingKeys.self)
        taken = try memory.decode([Kept].self, forKey: .taken).compactMap(\.fix)
        turnedDown = try memory.decode([String: Int].self, forKey: .turnedDown)
    }

    private struct Kept: Decodable {
        let fix: Taken?

        init(from decoder: any Decoder) throws { fix = try? Taken(from: decoder) }
    }
}

extension CoachAdvice {
    /// The lift the problem shows on, for its row; nil for one about the whole lifter.
    public var problemLift: String? {
        switch answer.kind {
        case .shortSleep, .moreCardio, .tired: nil
        case .limit, .missed, .gap, .stoppingEarly, .shortRest, .moreSets, .newLift: answer.exerciseId ?? pictured
        }
    }

    /// The SF Symbol that stands in when no lift does.
    public var symbol: String {
        switch answer.kind {
        case .shortSleep: "moon"
        case .moreCardio: "figure.run"
        case .limit, .missed, .gap, .stoppingEarly, .shortRest, .tired, .moreSets, .newLift: "arrow.down.right"
        }
    }

    /// The lift that pictures the fix: the new one, or the one it is about. Nil for one about the whole lifter.
    public var pictured: String? {
        switch fix.step {
        case .swap(let id): id
        case .addLift(let prescription): prescription.exerciseID
        case .addSets, .pushHarder, .restLonger, .fewerLegSets: answer.exerciseId
        case .lighterWeek, .sleepEarlier: nil
        }
    }
}
