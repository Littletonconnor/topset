/// A kind of record with its own id prefix, as in packages/schema/src/ids.ts.
public protocol IDKind {
    /// "ses" for sessions, "set" for sets.
    static var prefix: String { get }
}

/// A typed id: a prefix and a ULID, "ses_01JEB2W9K1C4F8T0V3M6Q7Z2HD". Each kind
/// is its own type, so a session id can't be passed where a set id belongs.
public struct TypedID<Kind: IDKind>: RawRepresentable, Hashable, Codable, Sendable, CustomStringConvertible {
    public let rawValue: String

    /// Accepts only `<prefix>_<ULID>`.
    public init?(rawValue: String) {
        let parts = rawValue.split(separator: "_", maxSplits: 1)
        guard parts.count == 2, parts[0] == Kind.prefix, ULID.isValid(parts[1]) else { return nil }
        self.rawValue = rawValue
    }

    /// A new id, made on the phone.
    public init() {
        rawValue = "\(Kind.prefix)_\(ULID.make())"
    }

    public var description: String { rawValue }

    public init(from decoder: any Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        guard let id = Self(rawValue: text) else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "Expected a \(Kind.prefix)_ id, got \(text)")
            )
        }
        self = id
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

public enum AthleteKind: IDKind { public static let prefix = "ath" }
public enum SessionKind: IDKind { public static let prefix = "ses" }
public enum SessionExerciseKind: IDKind { public static let prefix = "sex" }
public enum SetKind: IDKind { public static let prefix = "set" }
public enum ProgramKind: IDKind { public static let prefix = "prg" }
public enum VersionKind: IDKind { public static let prefix = "ver" }
public enum ProposalKind: IDKind { public static let prefix = "prp" }
public enum ChangeKind: IDKind { public static let prefix = "chg" }
public enum SessionOverrideKind: IDKind { public static let prefix = "ovr" }
public enum CustomExerciseKind: IDKind { public static let prefix = "cx" }
public enum SettingsKind: IDKind { public static let prefix = "stg" }
public enum GymKind: IDKind { public static let prefix = "gym" }
public enum ConnectionKind: IDKind { public static let prefix = "con" }
public enum FeedbackKind: IDKind { public static let prefix = "fbk" }
public enum InsightKind: IDKind { public static let prefix = "ins" }
public enum LifterGoalKind: IDKind { public static let prefix = "gol" }
public enum SuppressionKind: IDKind { public static let prefix = "sup" }

public typealias AthleteID = TypedID<AthleteKind>
public typealias SessionID = TypedID<SessionKind>
public typealias SessionExerciseID = TypedID<SessionExerciseKind>
public typealias SetID = TypedID<SetKind>
public typealias ProgramID = TypedID<ProgramKind>
public typealias VersionID = TypedID<VersionKind>
public typealias ProposalID = TypedID<ProposalKind>
public typealias ChangeID = TypedID<ChangeKind>
public typealias SessionOverrideID = TypedID<SessionOverrideKind>
public typealias CustomExerciseID = TypedID<CustomExerciseKind>
public typealias SettingsID = TypedID<SettingsKind>
public typealias GymID = TypedID<GymKind>
public typealias ConnectionID = TypedID<ConnectionKind>
public typealias FeedbackID = TypedID<FeedbackKind>
public typealias InsightID = TypedID<InsightKind>
public typealias LifterGoalID = TypedID<LifterGoalKind>
public typealias SuppressionID = TypedID<SuppressionKind>
