/// How a new program begins: a ready-made one from two questions or picked from
/// the shelves, built by the lifter, copied from one they've had, or asked of their AI. Onboarding's last step can pick one, so
/// `AppFeature` can open it too.
public enum ProgramStart: String, Identifiable, Sendable {
    /// Find my program: two questions, then a ready-made program fitted to the lifter, no AI.
    case forMe
    /// Every ready-made program, on shelves, for a lifter who would rather look around.
    case readyMade
    /// From your last 4 weeks: the days the lifter already repeats, reviewed the same way.
    case fromHistory
    case build
    case copy
    case ask
    /// A coach's program, pasted or in a photo, for their AI to write into Topset.
    case coachProgram

    public var id: String { rawValue }
}
