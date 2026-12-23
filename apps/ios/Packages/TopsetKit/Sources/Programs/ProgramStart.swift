/// How a new program begins: a ready-made one from two questions,
/// built by the lifter, copied from one they've had, or asked of their AI. Onboarding's last step can pick one, so
/// `AppFeature` can open it too.
public enum ProgramStart: String, Identifiable, Sendable {
    /// Find my program: two questions, then a ready-made program fitted to the lifter, no AI.
    case forMe
    /// From your last 4 weeks: the days the lifter already repeats, reviewed the same way.
    case fromHistory
    case build
    case copy
    case ask

    public var id: String { rawValue }
}
