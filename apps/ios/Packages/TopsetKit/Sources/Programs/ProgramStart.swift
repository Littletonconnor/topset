/// How a new program begins: built by Topset from the lifter's answers,
/// built by the lifter, copied from one they've had, or asked of their AI. Onboarding's last step can pick one, so
/// `AppFeature` can open it too.
public enum ProgramStart: String, Identifiable, Sendable {
    /// Build it for me: Topset's rules, no AI, reviewed before it starts.
    case forMe
    /// From your last 4 weeks: the days the lifter already repeats, reviewed the same way.
    case fromHistory
    case build
    case copy
    case ask

    public var id: String { rawValue }
}
